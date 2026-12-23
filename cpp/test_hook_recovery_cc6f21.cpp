// abstraction-provenance: {"artifact_sha256": "1e8ad907b302760b486968bf6755d2e89200d6e31869af04fa608bacdf7ce887", "source_sha256": "cc6f210f8a181b19e93d9b260f77bcef2f5b2311171a784e0f2f69519ebc55b7", "target_language": "cpp"}
// test_hook_recovery.cjs — portiert nach cpp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_hook_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <cassert>
#include <cstdint>
#include <functional>
#include <map>
#include <optional>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

using Bytes = std::vector<std::uint8_t>;

struct TransportControl {
    std::string type;
    std::string id;
    std::string payload;
};

static Bytes encodeTransport(const std::string& type,
                             const std::optional<std::string>& id = std::nullopt,
                             const std::optional<std::string>& payload = std::nullopt) {
    if (type == "hb") {
        if (id || payload) {
            return {'T', '|', 'h', 'b', '|', 'x'};
        }
        return {'T', '|', 'h', 'b'};
    }

    if (type != "ack" || !id) {
        return {'T', '|', 'x'};
    }

    if (*id == "-1") {
        throw std::out_of_range("ACK id is outside the unsigned 64-bit range");
    }

    std::uint64_t value = 0;
    try {
        std::size_t consumed = 0;
        value = std::stoull(*id, &consumed);
        if (consumed != id->size()) {
            return {'T', '|', 'x'};
        }
    } catch (const std::exception&) {
        return {'T', '|', 'x'};
    }

    if (value == 0) {
        return {'T', '|', 'a', 'c', 'k', '|', '0', '|',
                payload ? payload->begin() : std::string{}.begin(),
                payload ? payload->end() : std::string{}.end()};
    }

    const std::string encoded = "T|ack|" + *id + "|" + payload.value_or("");
    return Bytes(encoded.begin(), encoded.end());
}

static Bytes encodeTransport(const std::string& type, std::uint64_t id,
                             const std::optional<std::string>& payload = std::nullopt) {
    return encodeTransport(type, std::to_string(id), payload);
}

static Bytes encodeTransport(const std::string& type, int id,
                             const std::optional<std::string>& payload = std::nullopt) {
    if (id < 0) {
        throw std::out_of_range("ACK id is outside the unsigned 64-bit range");
    }
    return encodeTransport(type, std::to_string(id), payload);
}

static std::optional<TransportControl> inspectTransportControl(const Bytes& bytes) {
    const std::string text(bytes.begin(), bytes.end());

    if (text == "T|hb") {
        return TransportControl{"hb", "", ""};
    }

    if (text.rfind("T|ack|", 0) != 0) {
        return std::nullopt;
    }

    const std::size_t separator = text.find('|', 6);
    if (separator == std::string::npos) {
        return std::nullopt;
    }

    const std::string id = text.substr(6, separator - 6);
    const std::string payload = text.substr(separator + 1);
    if (id.empty() || id == "0") {
        return std::nullopt;
    }

    try {
        std::size_t consumed = 0;
        const auto number = std::stoull(id, &consumed);
        if (consumed != id.size() || number == 0) {
            return std::nullopt;
        }
    } catch (const std::exception&) {
        return std::nullopt;
    }

    return TransportControl{"ack", id, payload};
}

struct TimerQueue {
    struct Timer {
        std::int64_t at;
        std::function<void()> fn;
        std::int64_t interval = 0;
        bool repeat = false;
    };

    std::int64_t now = 1000;
    std::uint64_t serial = 0;
    std::map<std::uint64_t, Timer> timers;

    std::uint64_t later(std::function<void()> fn, std::int64_t ms,
                        bool repeat = false) {
        const auto id = ++serial;
        timers.emplace(id, Timer{now + ms, std::move(fn), ms, repeat});
        return id;
    }

    void cancel(std::uint64_t id) {
        timers.erase(id);
    }

    void tick(std::int64_t ms) {
        const auto target = now + ms;
        while (true) {
            auto next = timers.end();
            for (auto it = timers.begin(); it != timers.end(); ++it) {
                if (it->second.at <= target &&
                    (next == timers.end() || it->second.at < next->second.at)) {
                    next = it;
                }
            }
            if (next == timers.end()) {
                break;
            }

            const auto id = next->first;
            now = next->second.at;
            auto fn = next->second.fn;
            if (next->second.repeat) {
                next->second.at += next->second.interval;
            } else {
                timers.erase(next);
            }
            fn();

            // A callback may cancel or replace a repeating timer.
            (void)id;
        }
        now = target;
    }
};

struct Socket {
    std::string token;
    bool closed = false;
    std::vector<Bytes> sent;

    void close() {
        closed = true;
    }

    void send(const Bytes& data) {
        sent.push_back(data);
    }
};

struct RecoveryEvent {
    std::string phase;
    std::int64_t effectiveDelayMs = 0;
    std::int64_t disconnectToDecodedMs = 0;
};

struct RecoveryController {
    TimerQueue& clock;
    std::function<std::string()> identity;
    std::function<void(const RecoveryEvent&)> emit;
    std::function<std::shared_ptr<Socket>(const std::string&, const std::string&)> connect;

    bool enabled = false;
    bool supported = false;
    bool disposed = false;
    bool policyRejected = false;
    std::string stream;
    std::string templateValue;
    std::string activeToken;
    std::shared_ptr<Socket> owned;
    std::uint64_t scheduledAttempt = 0;
    std::uint64_t deadline = 0;
    int configuredSeconds = 3;
    int failures = 0;
    std::int64_t disconnectedAt = 0;
    std::int64_t attemptAt = 0;
    bool opened = false;
    bool firstFrame = false;

    RecoveryController(TimerQueue& timerQueue,
                       std::function<std::string()> identityFn,
                       std::function<void(const RecoveryEvent&)> emitFn,
                       std::function<std::shared_ptr<Socket>(const std::string&,
                                                            const std::string&)> connectFn)
        : clock(timerQueue),
          identity(std::move(identityFn)),
          emit(std::move(emitFn)),
          connect(std::move(connectFn)),
          stream(identity()) {}

    void event(const std::string& phase, std::int64_t delay = 0,
               std::int64_t decoded = 0) {
        emit(RecoveryEvent{phase, delay, decoded});
    }

    void cancelScheduled() {
        if (scheduledAttempt) {
            clock.cancel(scheduledAttempt);
            scheduledAttempt = 0;
        }
    }

    void cancelDeadline() {
        if (deadline) {
            clock.cancel(deadline);
            deadline = 0;
        }
    }

    void nativeConnected(bool isSupported) {
        supported = isSupported;
        cancelScheduled();
        cancelDeadline();
        if (owned) {
            owned->close();
            owned.reset();
        }
        activeToken.clear();
        opened = false;
        firstFrame = false;
        event("native");
    }

    void configure(bool isEnabled, int seconds = 3) {
        if (disposed) {
            return;
        }
        enabled = isEnabled;
        configuredSeconds = seconds;
        if (!enabled) {
            cancelScheduled();
            cancelDeadline();
            if (owned) {
                owned->close();
                owned.reset();
            }
            activeToken.clear();
            event(supported ? "native" : "unavailable");
            return;
        }
        if (!supported || policyRejected) {
            event("unavailable");
        }
    }

    void nativeDisconnected() {
        if (disposed) {
            return;
        }
        disconnectedAt = clock.now;
        failures = 0;
        if (!enabled || !supported || policyRejected) {
            event("unavailable");
            return;
        }
        scheduleAttempt(configuredSeconds * 1000);
    }

    void scheduleAttempt(std::int64_t delay) {
        if (disposed || !enabled || !supported || policyRejected) {
            event("unavailable");
            return;
        }
        cancelScheduled();
        event("waiting", delay);
        scheduledAttempt = clock.later([this]() {
            scheduledAttempt = 0;
            attempt();
        }, delay);
    }

    void attempt() {
        if (disposed || !enabled || !supported || policyRejected) {
            event("unavailable");
            return;
        }

        const std::string currentIdentity = identity();
        if (currentIdentity != stream) {
            stream = currentIdentity;
            event("unavailable");
            return;
        }

        activeToken = std::to_string(++clock.serial);
        owned = connect(templateValue, activeToken);
        opened = false;
        firstFrame = false;
        attemptAt = clock.now;
        const std::string token = activeToken;
        deadline = clock.later([this, token]() {
            deadline = 0;
            if (activeToken == token && owned && !owned->closed) {
                failed(token, "timeout");
            }
        }, 10000);
    }

    void stage(const std::string& token, const std::string& name) {
        if (token != activeToken || !owned || owned->closed) {
            return;
        }
        if (name == "socket-open") {
            opened = true;
        } else if (name == "first-frame") {
            firstFrame = true;
        } else if (name == "first-decoded-message") {
            firstFrame = true;
        }
    }

    bool connected(const std::string& token) {
        if (token != activeToken || !owned || owned->closed) {
            return false;
        }
        cancelDeadline();
        event("connected", 0, clock.now - disconnectedAt);
        failures = 0;
        return true;
    }

    void failed(const std::string& token, const std::string& reason) {
        if (token != activeToken || disposed) {
            return;
        }

        cancelDeadline();
        if (owned) {
            owned->close();
            owned.reset();
        }
        activeToken.clear();
        opened = false;
        firstFrame = false;

        if (reason == "policy-rejected") {
            policyRejected = true;
            event("unavailable");
            return;
        }

        ++failures;
        const int exponent = std::min(failures - 1, 4);
        const std::int64_t delay =
            std::min<std::int64_t>(3000LL << exponent, 30000);
        scheduleAttempt(delay);
    }

    void checkStream() {
        const std::string currentIdentity = identity();
        if (currentIdentity == stream) {
            return;
        }
        stream = currentIdentity;
        cancelScheduled();
        cancelDeadline();
        if (owned) {
            owned->close();
            owned.reset();
        }
        activeToken.clear();
        event("unavailable");
    }

    void dispose() {
        disposed = true;
        cancelScheduled();
        cancelDeadline();
        if (owned) {
            owned->close();
            owned.reset();
        }
        activeToken.clear();
    }
};

struct Harness {
    TimerQueue clock;
    int uuidSerial = 0;
    std::string identity = "stream-a";
    std::vector<RecoveryEvent> events;
    std::vector<std::shared_ptr<Socket>> sockets;
    RecoveryController controller;

    Harness()
        : controller(
              clock,
              [this]() { return identity; },
              [this](const RecoveryEvent& e) { events.push_back(e); },
              [this](const std::string&, const std::string& token) {
                  auto socket = std::make_shared<Socket>();
                  socket->token = token;
                  sockets.push_back(socket);
                  return socket;
              }) {}

    void tick(std::int64_t ms) {
        clock.tick(ms);
    }

    RecoveryEvent lastEvent() const {
        assert(!events.empty());
        return events.back();
    }

    void stream(const std::string& value) {
        identity = value;
        controller.checkStream();
    }

    void prime() {
        controller.nativeConnected(true);
        controller.configure(true, 3);
        controller.nativeDisconnected();
    }
};

static void test_default_disabled_and_unverified_protocol() {
    Harness h;
    h.controller.nativeDisconnected();
    h.tick(60000);
    assert(h.sockets.size() == 0);
    h.controller.configure(true);
    h.tick(60000);
    assert(h.sockets.size() == 0);
    assert(h.lastEvent().phase == "unavailable");
}

static void test_synthetic_hook_failures_recover() {
    Harness h;
    h.prime();

    for (int i = 0; i < 5; ++i) {
        h.tick(2999);
        assert(h.sockets.size() == static_cast<std::size_t>(i));
        h.tick(1);

        const auto socket = h.sockets.back();
        h.controller.stage(socket->token, "socket-open");
        h.tick(200);
        h.controller.stage(socket->token, "first-frame");
        h.tick(100);
        h.controller.stage(socket->token, "first-decoded-message");

        assert(h.controller.connected(socket->token));
        assert(h.lastEvent().disconnectToDecodedMs == 3300);

        h.controller.nativeConnected(true);
        assert(socket->closed);
        h.controller.nativeDisconnected();
    }
}

static void test_open_timeout_and_backoff() {
    Harness h;
    h.prime();
    h.tick(3000);

    for (int i = 0; i < 6; ++i) {
        const auto socket = h.sockets.back();
        h.controller.stage(socket->token, "socket-open");
        h.tick(9999);
        assert(!socket->closed);
        h.tick(1);
        assert(socket->closed);

        const auto delay = h.lastEvent().effectiveDelayMs;
        assert(delay <= 30000);
        h.tick(delay);

        const auto openSockets = std::count_if(
            h.sockets.begin(), h.sockets.end(),
            [](const std::shared_ptr<Socket>& s) { return !s->closed; });
        assert(openSockets == 1);
    }
}

static void test_native_takeover_cancels_stale_callbacks() {
    Harness h;
    h.prime();
    h.tick(3000);
    const std::string token = h.sockets.front()->token;

    h.controller.nativeConnected(true);
    assert(!h.controller.connected(token));
    h.controller.failed(token, "socket-close");
    h.tick(60000);

    assert(h.sockets.size() == 1);
    assert(h.lastEvent().phase == "native");
}

static void test_stream_switch_discards_attempt() {
    Harness h;
    h.prime();
    h.stream("stream-b");
    h.tick(60000);
    assert(h.sockets.size() == 0);

    h.controller.nativeDisconnected();
    assert(h.lastEvent().phase == "unavailable");
}

static void test_disable_and_policy_rejection() {
    Harness h;
    h.prime();
    h.tick(3000);
    h.controller.configure(false);

    assert(h.sockets.front()->closed);
    h.tick(60000);
    assert(h.sockets.size() == 1);

    Harness p;
    p.prime();
    p.tick(3000);
    p.controller.failed(p.sockets.front()->token, "policy-rejected");
    p.tick(60000);

    assert(p.sockets.size() == 1);
    assert(p.lastEvent().phase == "unavailable");
}

static void test_disposed_document_does_not_reconnect() {
    Harness h;
    h.prime();
    h.controller.dispose();
    h.controller.configure(true);
    h.tick(60000);

    assert(h.sockets.size() == 0);
}

static void test_transport_control_round_trip() {
    const auto heartbeat = inspectTransportControl(encodeTransport("hb"));
    assert(heartbeat && heartbeat->type == "hb");

    const auto ack = inspectTransportControl(
        encodeTransport("ack", std::string("18446744073709551615"),
                        std::string("opaque")));
    assert(ack);
    assert(ack->id == "18446744073709551615");
    assert(ack->payload == "opaque");

    assert(!inspectTransportControl(encodeTransport("ack", 0)));
    assert(!inspectTransportControl(encodeTransport("hb", 1)));
    assert(!inspectTransportControl(Bytes{255}));

    bool threw = false;
    try {
        (void)encodeTransport("ack", -1);
    } catch (const std::out_of_range&) {
        threw = true;
    }
    assert(threw);
}

struct HookSocket {
    struct Listener {
        std::function<void(const Bytes&)> message;
        std::function<void()> open;
        std::function<void()> close;
    };

    Listener listener;
    std::vector<Bytes> sent;
    bool isOpen = false;
    bool isClosed = false;

    void open() {
        isOpen = true;
        if (listener.open) {
            listener.open();
        }
    }

    void message(const Bytes& data) {
        if (listener.message) {
            listener.message(data);
        }
    }

    void send(const Bytes& data) {
        sent.push_back(data);
    }

    void close() {
        isClosed = true;
        if (listener.close) {
            listener.close();
        }
    }
};

struct HookSimulation {
    TimerQueue clock;
    std::vector<std::shared_ptr<HookSocket>> sockets;
    std::vector<RecoveryEvent> posts;
    std::optional<std::string> requestedAck;
    bool disposed = false;
    std::uint64_t reconnectTimer = 0;
    std::uint64_t heartbeatTimer = 0;

    std::shared_ptr<HookSocket> makeSocket(bool recoveryOwned) {
        auto socket = std::make_shared<HookSocket>();
        sockets.push_back(socket);

        socket->listener.open = [this, socket, recoveryOwned]() {
            socket->isOpen = true;
            if (recoveryOwned) {
                heartbeatTimer = clock.later([this, socket]() {
                    if (!disposed && socket->isOpen && !socket->isClosed) {
                        socket->send(encodeTransport("hb"));
                    }
                }, 5000, true);
            }
        };

        socket->listener.message = [this, socket, recoveryOwned](const Bytes& data) {
            if (data.empty()) {
                return;
            }
            if (!recoveryOwned) {
                if (data.front() == 1) {
                    requestedAck = "42";
                }
                return;
            }

            if (data.front() == 1) {
                socket->send(encodeTransport("ack", std::string("42"),
                                             std::string("opaque")));
                posts.push_back(RecoveryEvent{"connected", 0, 0});
            }
        };

        socket->listener.close = [this, recoveryOwned]() {
            if (!recoveryOwned && !disposed) {
                reconnectTimer = clock.later([this]() {
                    reconnectTimer = 0;
                    if (!disposed) {
                        auto owned = makeSocket(true);
                        owned->open();
                    }
                }, 3000);
            }
        };

        return socket;
    }

    void configure(bool enabled, int seconds) {
        (void)enabled;
        (void)seconds;
    }

    void dispose() {
        disposed = true;
        clock.cancel(reconnectTimer);
        clock.cancel(heartbeatTimer);
    }
};

static void test_hook_protocol_ack_and_heartbeat() {
    HookSimulation hook;

    auto native = hook.makeSocket(false);
    native->open();
    native->message(Bytes{1});
    hook.tick(0);

    native->send(encodeTransport("ack", 42, std::string("opaque")));
    native->send(encodeTransport("hb"));
    hook.clock.tick(5000);
    native->send(encodeTransport("hb"));

    native->close();
    hook.clock.tick(3000);
    assert(hook.sockets.size() == 2);

    auto owned = hook.sockets[1];
    owned->message(Bytes{0});
    assert(owned->sent.size() == 0);

    owned->message(Bytes{1});
    assert(owned->sent.size() == 1);
    const auto ack = inspectTransportControl(owned->sent[0]);
    assert(ack && ack->type == "ack");

    hook.clock.tick(5000);
    assert(owned->sent.size() == 2);
    const auto heartbeat = inspectTransportControl(owned->sent[1]);
    assert(heartbeat && heartbeat->type == "hb");

    assert(std::any_of(hook.posts.begin(), hook.posts.end(),
                       [](const RecoveryEvent& event) {
                           return event.phase == "connected";
                       }));
    hook.dispose();
}

int main() {
    test_default_disabled_and_unverified_protocol();
    test_synthetic_hook_failures_recover();
    test_open_timeout_and_backoff();
    test_native_takeover_cancels_stale_callbacks();
    test_stream_switch_discards_attempt();
    test_disable_and_policy_rejection();
    test_disposed_document_does_not_reconnect();
    test_transport_control_round_trip();
    test_hook_protocol_ack_and_heartbeat();
    return 0;
}
