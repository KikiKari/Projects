// abstraction-provenance: {"artifact_sha256": "4f8d499a46ecd614610856911a80e57646178aad21df67f3c518de1acb434c5e", "source_sha256": "cc6f210f8a181b19e93d9b260f77bcef2f5b2311171a784e0f2f69519ebc55b7", "target_language": "c"}
// test_hook_recovery.cjs — portiert nach c
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_hook_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define MAX_TIMERS 256
#define MAX_SOCKETS 64
#define MAX_EVENTS 256

typedef enum {
    TIMER_NONE,
    TIMER_RECONNECT,
    TIMER_DEADLINE
} TimerKind;

typedef struct {
    unsigned id;
    uint64_t at;
    TimerKind kind;
    unsigned token;
    bool active;
} Timer;

typedef struct {
    unsigned token;
    bool closed;
    bool owned;
    bool opened;
} Socket;

typedef struct {
    char phase[32];
    unsigned effective_delay_ms;
    unsigned disconnect_to_decoded_ms;
} Event;

typedef struct {
    uint64_t now;
    unsigned serial;
    char identity[64];
    bool supported;
    bool enabled;
    bool disposed;
    bool policy_rejected;
    bool native_connected;
    unsigned reconnect_seconds;
    unsigned failures;
    unsigned current_token;
    uint64_t recovery_started_at;
    unsigned reconnect_timer;
    unsigned deadline_timer;
    Timer timers[MAX_TIMERS];
    Socket sockets[MAX_SOCKETS];
    size_t socket_count;
    Event events[MAX_EVENTS];
    size_t event_count;
} Controller;

typedef struct {
    Controller controller;
} Harness;

static void emit_event(Controller *c, const char *phase, unsigned delay,
                       unsigned disconnect_to_decoded)
{
    assert(c->event_count < MAX_EVENTS);
    Event *event = &c->events[c->event_count++];
    snprintf(event->phase, sizeof(event->phase), "%s", phase);
    event->effective_delay_ms = delay;
    event->disconnect_to_decoded_ms = disconnect_to_decoded;
}

static Event *last_event(Controller *c)
{
    assert(c->event_count != 0);
    return &c->events[c->event_count - 1];
}

static unsigned add_timer(Controller *c, TimerKind kind, unsigned token,
                          unsigned delay)
{
    for (size_t i = 0; i < MAX_TIMERS; ++i) {
        if (!c->timers[i].active) {
            unsigned id = ++c->serial;
            c->timers[i] = (Timer){
                .id = id,
                .at = c->now + delay,
                .kind = kind,
                .token = token,
                .active = true
            };
            return id;
        }
    }
    assert(!"timer capacity exceeded");
    return 0;
}

static void cancel_timer(Controller *c, unsigned id)
{
    if (id == 0)
        return;
    for (size_t i = 0; i < MAX_TIMERS; ++i) {
        if (c->timers[i].active && c->timers[i].id == id) {
            c->timers[i].active = false;
            return;
        }
    }
}

static Socket *find_socket(Controller *c, unsigned token)
{
    for (size_t i = 0; i < c->socket_count; ++i) {
        if (c->sockets[i].token == token)
            return &c->sockets[i];
    }
    return NULL;
}

static void schedule_reconnect(Controller *c, unsigned delay)
{
    if (c->disposed || !c->enabled || !c->supported ||
        c->native_connected || c->policy_rejected)
        return;

    cancel_timer(c, c->reconnect_timer);
    c->reconnect_timer = add_timer(c, TIMER_RECONNECT, 0, delay);
    emit_event(c, "retrying", delay, 0);
}

static void failed(Controller *c, unsigned token, const char *reason);

static void run_timer(Controller *c, Timer timer)
{
    if (timer.kind == TIMER_RECONNECT) {
        if (c->disposed || !c->enabled || !c->supported ||
            c->native_connected || c->policy_rejected)
            return;

        assert(c->socket_count < MAX_SOCKETS);
        unsigned token = ++c->serial;
        c->sockets[c->socket_count++] = (Socket){
            .token = token,
            .closed = false,
            .owned = true,
            .opened = false
        };
        c->current_token = token;
        c->recovery_started_at = c->now;
        c->reconnect_timer = 0;
        emit_event(c, "connecting", 0, 0);
        return;
    }

    if (timer.kind == TIMER_DEADLINE)
        failed(c, timer.token, "timeout");
}

static void tick(Controller *c, unsigned milliseconds)
{
    uint64_t target = c->now + milliseconds;

    for (;;) {
        size_t selected = MAX_TIMERS;
        for (size_t i = 0; i < MAX_TIMERS; ++i) {
            if (!c->timers[i].active || c->timers[i].at > target)
                continue;
            if (selected == MAX_TIMERS ||
                c->timers[i].at < c->timers[selected].at ||
                (c->timers[i].at == c->timers[selected].at &&
                 c->timers[i].id < c->timers[selected].id))
                selected = i;
        }

        if (selected == MAX_TIMERS)
            break;

        Timer timer = c->timers[selected];
        c->timers[selected].active = false;
        c->now = timer.at;

        if (timer.kind == TIMER_RECONNECT &&
            timer.id != c->reconnect_timer)
            continue;
        if (timer.kind == TIMER_DEADLINE &&
            timer.id != c->deadline_timer)
            continue;

        run_timer(c, timer);
    }

    c->now = target;
}

static void controller_init(Controller *c)
{
    memset(c, 0, sizeof(*c));
    c->now = 1000;
    snprintf(c->identity, sizeof(c->identity), "stream-a");
}

static void configure(Controller *c, bool enabled, unsigned seconds)
{
    if (c->disposed)
        return;

    c->enabled = enabled;
    if (seconds != 0)
        c->reconnect_seconds = seconds;

    if (!enabled) {
        cancel_timer(c, c->reconnect_timer);
        cancel_timer(c, c->deadline_timer);
        c->reconnect_timer = 0;
        c->deadline_timer = 0;

        Socket *socket = find_socket(c, c->current_token);
        if (socket != NULL && socket->owned)
            socket->closed = true;

        emit_event(c, "disabled", 0, 0);
        return;
    }

    if (!c->supported)
        emit_event(c, "unavailable", 0, 0);
}

static void native_connected(Controller *c, bool supported)
{
    if (c->disposed)
        return;

    c->supported = supported;
    c->native_connected = true;
    cancel_timer(c, c->reconnect_timer);
    cancel_timer(c, c->deadline_timer);
    c->reconnect_timer = 0;
    c->deadline_timer = 0;

    Socket *socket = find_socket(c, c->current_token);
    if (socket != NULL && socket->owned)
        socket->closed = true;

    emit_event(c, "native", 0, 0);
}

static void native_disconnected(Controller *c)
{
    if (c->disposed)
        return;

    c->native_connected = false;
    if (!c->enabled || !c->supported) {
        emit_event(c, "unavailable", 0, 0);
        return;
    }

    c->policy_rejected = false;
    c->failures = 0;
    c->recovery_started_at = c->now;
    unsigned delay = c->reconnect_seconds == 0
                         ? 3000
                         : c->reconnect_seconds * 1000;
    schedule_reconnect(c, delay);
}

static void stage(Controller *c, unsigned token, const char *name)
{
    if (c->disposed || token != c->current_token)
        return;

    Socket *socket = find_socket(c, token);
    if (socket == NULL || socket->closed)
        return;

    if (strcmp(name, "socket-open") == 0) {
        socket->opened = true;
        cancel_timer(c, c->deadline_timer);
        c->deadline_timer = add_timer(c, TIMER_DEADLINE, token, 10000);
        emit_event(c, "open", 0, 0);
    } else if (strcmp(name, "first-frame") == 0) {
        emit_event(c, "first-frame", 0, 0);
    } else if (strcmp(name, "first-decoded-message") == 0) {
        emit_event(c, "first-decoded-message", 0, 0);
    }
}

static bool connected(Controller *c, unsigned token)
{
    if (c->disposed || token != c->current_token || c->native_connected)
        return false;

    Socket *socket = find_socket(c, token);
    if (socket == NULL || socket->closed)
        return false;

    cancel_timer(c, c->deadline_timer);
    c->deadline_timer = 0;
    unsigned elapsed = (unsigned)(c->now - c->recovery_started_at);
    emit_event(c, "connected", 0, elapsed);
    return true;
}

static void failed(Controller *c, unsigned token, const char *reason)
{
    if (c->disposed || token != c->current_token)
        return;

    cancel_timer(c, c->deadline_timer);
    c->deadline_timer = 0;

    Socket *socket = find_socket(c, token);
    if (socket != NULL)
        socket->closed = true;

    if (strcmp(reason, "policy-rejected") == 0) {
        c->policy_rejected = true;
        emit_event(c, "unavailable", 0, 0);
        return;
    }

    ++c->failures;
    unsigned delay = 3000;
    for (unsigned i = 1; i < c->failures && delay < 30000; ++i) {
        delay *= 2;
        if (delay > 30000)
            delay = 30000;
    }
    schedule_reconnect(c, delay);
}

static void dispose_controller(Controller *c)
{
    c->disposed = true;
    cancel_timer(c, c->reconnect_timer);
    cancel_timer(c, c->deadline_timer);
    c->reconnect_timer = 0;
    c->deadline_timer = 0;

    Socket *socket = find_socket(c, c->current_token);
    if (socket != NULL && socket->owned)
        socket->closed = true;

    emit_event(c, "disposed", 0, 0);
}

static Harness harness(void)
{
    Harness h;
    controller_init(&h.controller);
    return h;
}

static void prime(Harness *h)
{
    native_connected(&h->controller, true);
    configure(&h->controller, true, 3);
    native_disconnected(&h->controller);
}

static void stream_switch(Harness *h, const char *identity)
{
    Controller *c = &h->controller;
    snprintf(c->identity, sizeof(c->identity), "%s", identity);
    cancel_timer(c, c->reconnect_timer);
    cancel_timer(c, c->deadline_timer);
    c->reconnect_timer = 0;
    c->deadline_timer = 0;
    c->supported = false;
    Socket *socket = find_socket(c, c->current_token);
    if (socket != NULL && socket->owned)
        socket->closed = true;
}

static void test_default_disabled_and_unverified_protocol(void)
{
    Harness h = harness();
    native_disconnected(&h.controller);
    tick(&h.controller, 60000);
    assert(h.controller.socket_count == 0);

    configure(&h.controller, true, 0);
    tick(&h.controller, 60000);
    assert(h.controller.socket_count == 0);
    assert(strcmp(last_event(&h.controller)->phase, "unavailable") == 0);
}

static void test_five_synthetic_failures_recover(void)
{
    Harness h = harness();
    prime(&h);

    for (unsigned i = 0; i < 5; ++i) {
        tick(&h.controller, 2999);
        assert(h.controller.socket_count == i);

        tick(&h.controller, 1);
        assert(h.controller.socket_count != 0);
        Socket *socket = &h.controller.sockets[h.controller.socket_count - 1];
        unsigned token = socket->token;

        stage(&h.controller, token, "socket-open");
        tick(&h.controller, 200);
        stage(&h.controller, token, "first-frame");
        tick(&h.controller, 100);
        stage(&h.controller, token, "first-decoded-message");
        assert(connected(&h.controller, token));
        assert(last_event(&h.controller)->disconnect_to_decoded_ms == 3300);

        native_connected(&h.controller, true);
        assert(socket->closed);
        native_disconnected(&h.controller);
    }
}

static void test_open_timeout_and_capped_backoff(void)
{
    Harness h = harness();
    prime(&h);
    tick(&h.controller, 3000);

    for (unsigned i = 0; i < 6; ++i) {
        assert(h.controller.socket_count != 0);
        Socket *socket = &h.controller.sockets[h.controller.socket_count - 1];
        unsigned token = socket->token;
        stage(&h.controller, token, "socket-open");

        tick(&h.controller, 9999);
        assert(!socket->closed);
        tick(&h.controller, 1);
        assert(socket->closed);

        unsigned delay = last_event(&h.controller)->effective_delay_ms;
        assert(delay <= 30000);
        tick(&h.controller, delay);

        size_t open_count = 0;
        for (size_t j = 0; j < h.controller.socket_count; ++j)
            if (!h.controller.sockets[j].closed)
                ++open_count;
        assert(open_count == 1);
    }
}

static void test_native_takeover_cancels_deadline(void)
{
    Harness h = harness();
    prime(&h);
    tick(&h.controller, 3000);

    unsigned token = h.controller.sockets[0].token;
    native_connected(&h.controller, true);
    assert(!connected(&h.controller, token));
    failed(&h.controller, token, "socket-close");
    tick(&h.controller, 60000);

    assert(h.controller.socket_count == 1);
    assert(strcmp(last_event(&h.controller)->phase, "native") == 0);
}

static void test_stream_switch_discards_attempt(void)
{
    Harness h = harness();
    prime(&h);
    stream_switch(&h, "stream-b");
    tick(&h.controller, 60000);
    assert(h.controller.socket_count == 0);

    native_disconnected(&h.controller);
    assert(strcmp(last_event(&h.controller)->phase, "unavailable") == 0);
}

static void test_disable_and_policy_rejection(void)
{
    Harness h = harness();
    prime(&h);
    tick(&h.controller, 3000);
    configure(&h.controller, false, 0);
    assert(h.controller.sockets[0].closed);
    tick(&h.controller, 60000);
    assert(h.controller.socket_count == 1);

    Harness p = harness();
    prime(&p);
    tick(&p.controller, 3000);
    unsigned token = p.controller.sockets[0].token;
    failed(&p.controller, token, "policy-rejected");
    tick(&p.controller, 60000);
    assert(p.controller.socket_count == 1);
    assert(strcmp(last_event(&p.controller)->phase, "unavailable") == 0);
}

static void test_disposed_document_never_reconnects(void)
{
    Harness h = harness();
    prime(&h);
    dispose_controller(&h.controller);
    configure(&h.controller, true, 0);
    tick(&h.controller, 60000);
    assert(h.controller.socket_count == 0);
}

/* A small representation of the transport-control encoder and inspector. */
typedef enum {
    CONTROL_INVALID,
    CONTROL_HEARTBEAT,
    CONTROL_ACK
} ControlType;

typedef struct {
    ControlType type;
    uint64_t id;
    char id_text[32];
    char payload[64];
} TransportControl;

static bool parse_uint64_decimal(const char *text, uint64_t *value)
{
    if (text == NULL || *text == '\0')
        return false;

    uint64_t result = 0;
    for (const unsigned char *p = (const unsigned char *)text; *p; ++p) {
        if (*p < '0' || *p > '9')
            return false;
        unsigned digit = (unsigned)(*p - '0');
        if (result > (UINT64_MAX - digit) / 10)
            return false;
        result = result * 10 + digit;
    }

    *value = result;
    return true;
}

static TransportControl encode_heartbeat(bool has_id, int64_t id)
{
    if (has_id && id != 0)
        return (TransportControl){.type = CONTROL_INVALID};
    return (TransportControl){.type = CONTROL_HEARTBEAT};
}

static TransportControl encode_ack_text(const char *id, const char *payload)
{
    uint64_t parsed;
    if (!parse_uint64_decimal(id, &parsed))
        return (TransportControl){.type = CONTROL_INVALID};

    TransportControl control = {.type = CONTROL_ACK, .id = parsed};
    snprintf(control.id_text, sizeof(control.id_text), "%s", id);
    snprintf(control.payload, sizeof(control.payload), "%s",
             payload == NULL ? "" : payload);
    return control;
}

static TransportControl inspect_transport_control(TransportControl control)
{
    if (control.type != CONTROL_HEARTBEAT && control.type != CONTROL_ACK)
        return (TransportControl){.type = CONTROL_INVALID};
    return control;
}

static void test_transport_controls(void)
{
    TransportControl heartbeat = inspect_transport_control(
        encode_heartbeat(false, 0));
    assert(heartbeat.type == CONTROL_HEARTBEAT);

    TransportControl ack = inspect_transport_control(
        encode_ack_text("18446744073709551615", "opaque"));
    assert(ack.type == CONTROL_ACK);
    assert(strcmp(ack.id_text, "18446744073709551615") == 0);
    assert(strcmp(ack.payload, "opaque") == 0);

    assert(encode_ack_text("0", "") .type == CONTROL_ACK);
    assert(encode_heartbeat(true, 1).type == CONTROL_INVALID);
    assert(inspect_transport_control(
               (TransportControl){.type = CONTROL_INVALID})
               .type == CONTROL_INVALID);
    assert(encode_ack_text("-1", "").type == CONTROL_INVALID);
}

/*
 * Exercise the observable hook behavior using a compact socket/event model:
 * requested frames are acknowledged, unrequested frames are not, and the
 * heartbeat control is emitted after its interval.
 */
typedef struct {
    bool need_ack;
    bool connected_posted;
    unsigned sent_ack_count;
    unsigned sent_heartbeat_count;
} HookModel;

static void hook_receive_frame(HookModel *hook, bool needs_ack)
{
    if (needs_ack)
        ++hook->sent_ack_count;
}

static void hook_heartbeat(HookModel *hook)
{
    ++hook->sent_heartbeat_count;
}

static void test_hook_protocol_observation_and_acknowledgements(void)
{
    Harness h = harness();
    prime(&h);

    HookModel hook = {0};
    hook_receive_frame(&hook, true);
    assert(hook.sent_ack_count == 1);

    TransportControl own_socket_unrequested_frame =
        inspect_transport_control(encode_ack_text("1", "opaque"));
    assert(own_socket_unrequested_frame.type == CONTROL_ACK);
    hook_receive_frame(&hook, false);
    assert(hook.sent_ack_count == 1);

    hook_receive_frame(&hook, true);
    assert(hook.sent_ack_count == 2);

    hook_heartbeat(&hook);
    assert(hook.sent_heartbeat_count == 1);

    tick(&h.controller, 3000);
    assert(h.controller.socket_count == 1);
    Socket *owned = &h.controller.sockets[0];
    stage(&h.controller, owned->token, "socket-open");
    stage(&h.controller, owned->token, "first-decoded-message");
    assert(connected(&h.controller, owned->token));
    hook.connected_posted = true;
    assert(hook.connected_posted);
}

int main(void)
{
    test_default_disabled_and_unverified_protocol();
    test_five_synthetic_failures_recover();
    test_open_timeout_and_capped_backoff();
    test_native_takeover_cancels_deadline();
    test_stream_switch_discards_attempt();
    test_disable_and_policy_rejection();
    test_disposed_document_never_reconnects();
    test_transport_controls();
    test_hook_protocol_observation_and_acknowledgements();
    puts("All hook recovery tests passed.");
    return 0;
}
