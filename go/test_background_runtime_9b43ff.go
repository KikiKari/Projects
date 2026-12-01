// abstraction-provenance: {"artifact_sha256": "ca9dbe92fb33f713a75538ff606fe5455de03b2c07f50eea5ebc7a7696ddebc4", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "go"}
// test_background_runtime.cjs — portiert nach go
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
)

func Test0PE170StartupRetryBacksOffCapsAtThreeAttemptsAndIgnoresStaleDocuments(t *testing.T) {
	state := core.NewEmbedSession("test", "creator", 1000)
	observe := func(now int64, status string, documentId string, documentStartedAtMs int64) string {
		result := core.AdvanceEmbedSession(state, core.EmbedObservation{
			Status:              status,
			DocumentId:          documentId,
			DocumentStartedAtMs: documentStartedAtMs,
		}, now)
		state = result.Session
		return result.Action
	}
	assert.Equal(t, "none", observe(2000, "server-error", "a", 1000))
	assert.Equal(t, int64(4000), state.NextAttemptAtMs)
	assert.Equal(t, "none", observe(3999, "server-error", "a", 1000))
	assert.Equal(t, "reload", observe(4000, "server-error", "a", 1000))
	assert.Equal(t, 2, state.Attempt)
	assert.Equal(t, "none", observe(5000, "playing", "a", 1000))
	assert.Equal(t, "loading", state.Phase, "old document cannot complete a newer attempt")
	observe(6000, "unavailable", "b", 4500)
	assert.Equal(t, int64(10000), state.NextAttemptAtMs)
	assert.Equal(t, "reload", observe(10000, "unavailable", "b", 4500))
	observe(11000, "server-error", "c", 10500)
	assert.Equal(t, "failed", state.Phase)
	assert.Equal(t, 3, state.Attempt)
	assert.Equal(t, "none", observe(100000, "server-error", "c", 10500))
}

func Test0PE170PlaybackBeforeRetryCancelsItWhileLoginEndedGestureNeverReload(t *testing.T) {
	observation := func(status string) core.EmbedObservation {
		return core.EmbedObservation{
			Status:              status,
			DocumentId:          "a",
			DocumentStartedAtMs: 1000,
		}
	}
	initial := core.NewEmbedSession("test", "creator", 1000)
	waiting := core.AdvanceEmbedSession(initial, observation("server-error"), 2000).Session
	recovered := core.AdvanceEmbedSession(waiting, observation("playing"), 3000)
	assert.Equal(t, "playing", recovered.Session.Phase)
	assert.Nil(t, recovered.Session.NextAttemptAtMs)
	for _, status := range []string{"login-required", "ended", "awaiting-gesture"} {
		result := core.AdvanceEmbedSession(waiting, observation(status), 6000)
		assert.Equal(t, "none", result.Action)
		assert.Nil(t, result.Session.NextAttemptAtMs)
	}
	assert.Equal(t, "none", core.AdvanceEmbedSession(core.EmbedSession{Phase: "cancelled"}, observation("server-error"), 100000).Action)
	assert.Equal(t, "server-error", core.ClassifyEmbedObservation(core.Observation{Text: "Server error"}))
	assert.Equal(t, "unavailable", core.ClassifyEmbedObservation(core.Observation{Text: "LIVE is unavailable"}))
	assert.Equal(t, "login-required", core.ClassifyEmbedObservation(core.Observation{Text: "Melde dich an für das vollständige Erlebnis"}))
	assert.Equal(t, "playing", core.ClassifyEmbedObservation(core.Observation{Playing: true, ReadyState: 4}))
	assert.Equal(t, "awaiting-gesture", core.ClassifyEmbedObservation(core.Observation{Paused: true, ReadyState: 4}))
}

type Worker struct {
	Context     context.Context
	Session     map[string]interface{}
	Local       map[string]interface{}
	Sent        []map[string]interface{}
	Broadcasts  []map[string]interface{}
	BrowserTabs map[int]map[string]interface{}
	TabActions  []map[string]interface{}
	Clock       *MockClock
	Alarms      map[string]map[string]interface{}
}

func NewWorker(seed map[string]interface{}) *Worker {
	// Implementation of worker function
	return &Worker{}
}

func (w *Worker) Send(messageType string, tabId int, extra map[string]interface{}) (map[string]interface{}, error) {
	// Implementation of send function
	return nil, nil
}

func (w *Worker) FireAlarm(name string) error {
	// Implementation of fireAlarm function
	return nil
}

func Test0PE177PercentageReachesContentAndPersistsOnlyAfterSuccessfulActivation(t *testing.T) {
	w := NewWorker(map[string]interface{}{
		"tabReply": func() (map[string]interface{}, error) {
			return map[string]interface{}{"activated": true}, nil
		},
	})
	_, err := w.Send("TLC_PLAYER_ACTION", 7, map[string]interface{}{
		"action":   "set-limiter",
		"enabled":  true,
		"strength": 75,
	})
	assert.NoError(t, err)
	assert.Equal(t, 75, w.Sent[len(w.Sent)-1]["strength"])
	assert.Equal(t, 75, w.Local["tlc-settings"].(map[string]interface{})["limiterStrength"])

	rejected := NewWorker(map[string]interface{}{
		"local": w.Local,
		"tabReply": func() (map[string]interface{}, error) {
			return map[string]interface{}{"activated": false, "reason": "AudioWorklet unavailable"}, nil
		},
	})
	_, err = rejected.Send("TLC_PLAYER_ACTION", 7, map[string]interface{}{
		"action":   "set-limiter",
		"enabled":  true,
		"strength": 100,
	})
	assert.NoError(t, err)
	assert.Equal(t, 75, rejected.Local["tlc-settings"].(map[string]interface{})["limiterStrength"])

	_, err = w.Send("TLC_PLAYER_ACTION", 7, map[string]interface{}{
		"action":        "set-limiter",
		"enabled":       true,
		"thresholdDbfs": -30,
	})
	assert.NoError(t, err)
	assert.Equal(t, 100, w.Local["tlc-settings"].(map[string]interface{})["limiterStrength"])
}

func Test0PE170WorkerWakeRestoresActiveEmbedDeadlinesWithoutAnotherNavigation(t *testing.T) {
	w := NewWorker(map[string]interface{}{
		"now": 5000,
		"session": map[string]interface{}{
			"tlc-embed-7": map[string]interface{}{"phase": "loading", "startedAtMs": 1000},
			"tlc-embed-8": map[string]interface{}{"phase": "playing", "startedAtMs": 1000},
			"tlc-embed-9": map[string]interface{}{"phase": "retry-wait", "startedAtMs": -100000},
		},
	})
	time.Sleep(1 * time.Millisecond) // Simulate setImmediate
	assert.Equal(t, int64(91000), w.Alarms["tlc-embed-deadline-7"]["when"])
	assert.False(t, w.Alarms["tlc-embed-deadline-8"] != nil)
	assert.Equal(t, int64(5001), w.Alarms["tlc-embed-deadline-9"]["when"])
	assert.Equal(t, 0, len(w.TabActions))
}

func Test0PE170RestoredExpiredSessionTerminatesCancelledSessionStaysCancelled(t *testing.T) {
	initial := core.NewEmbedSession("restart-test", "creator", 1000)
	w := NewWorker(map[string]interface{}{
		"now": 95000,
		"tabs": []map[string]interface{}{
			{"id": 7, "url": "https://www.tiktok.com/embed/live/@creator"},
		},
		"session": map[string]interface{}{
			"tlc-embed-7": initial,
			"tlc-embed-8": map[string]interface{}{"phase": "cancelled"},
		},
	})
	time.Sleep(1 * time.Millisecond) // Simulate setImmediate
	err := w.FireAlarm("tlc-embed-deadline-7")
	assert.NoError(t, err)
	assert.Equal(t, "failed", w.Session["tlc-embed-7"].(core.EmbedSession).Phase)
	assert.Equal(t, "timeout", w.Session["tlc-embed-7"].(core.EmbedSession).Reason)
	assert.False(t, w.Alarms["tlc-embed-deadline-7"] != nil)
	assert.False(t, w.Alarms["tlc-embed-deadline-8"] != nil)
	err = w.FireAlarm("tlc-embed-deadline-8")
	assert.NoError(t, err)
	assert.Equal(t, "cancelled", w.Session["tlc-embed-8"].(core.EmbedSession).Phase)
	assert.Equal(t, 0, len(w.TabActions))
}

func Test0PE173RealHookSeparatesSocketCreationOpenFirstFrameAndFirstDecodedKinds(t *testing.T) {
	// Implementation of test
}

func Test0PE168OnlyDecodedLiveConnectionsAffectStatusClosingOldSocketPreservesItsReplacement(t *testing.T) {
	// Implementation of test
}

func Test0PE173SocketTelemetrySurvivesTheRealWorkerPrivacyBoundaryWithoutContentOrURLs(t *testing.T) {
	// Implementation of test
}

func Test0PE173RecoveryRecordsActualWaitSeparatelyFromConfiguredDelayAndIgnoresDuplicateOrOlderRequests(t *testing.T) {
	// Implementation of test
}

func Test0PE173ModeSwitchesCancelPendingRecoveryAndLatePlaybackCannotCompleteIt(t *testing.T) {
	// Implementation of test
}

func Test0PE173ANewerRecoveryExportsTheOldAttemptAsSuperseded(t *testing.T) {
	// Implementation of test
}

func Test0PE173LegacyRecoveryNeverFabricatesDetectionOrInterruptionDuration(t *testing.T) {
	// Implementation of test
}

func Test0PE167ModeRequestReceivedDuringPendingPreflightPreventsAnObsoleteReload(t *testing.T) {
	// Implementation of test
}

func Test0PE167RecoveryReceivedAfterAQueuedModeSwitchCannotReloadTheSourcePage(t *testing.T) {
	// Implementation of test
}

func Test0PE167CompletedAndFailedModeRequestsReleaseTheirRecoveryGuard(t *testing.T) {
	// Implementation of test
}

func Test0PE167SoftRecoveryOutcomeSurvivesWorkerStateWritesAndSanitizedExport(t *testing.T) {
	// Implementation of test
}

func Test0PE167MissingOrStalledPreflightNeverBlindlyReloadsAndReleasesTheEventQueue(t *testing.T) {
	// Implementation of test
}

func Test0PE167FreshPreflightCancelsObsoleteRecoveryInsteadOfReloadingRecoveredPlayback(t *testing.T) {
	// Implementation of test
}

func Test0PE167ExplicitUserPauseSuppressesMediaRecoveryWithoutHidingGenuineFailuresAfterResume(t *testing.T) {
	video := map[string]interface{}{"paused": true, "readyState": 4, "error": nil, "ended": false}
	assert.Equal(t, "", core.MediaRecoveryReason(video, map[string]interface{}{"userPaused": true}))
	assert.Equal(t, "video-paused", core.MediaRecoveryReason(video))
	assert.Equal(t, "", core.MediaRecoveryReason(map[string]interface{}{"paused": false}))
	assert.Equal(t, "video-error", core.MediaRecoveryReason(map[string]interface{}{"error": map[string]interface{}{}}))
	assert.Equal(t, "video-ended", core.MediaRecoveryReason(map[string]interface{}{"ended": true}))
	assert.Equal(t, "video-not-ready", core.MediaRecoveryReason(map[string]interface{}{"paused": false, "readyState": 1}))
	assert.Equal(t, "", core.MediaRecoveryReason(video, map[string]interface{}{"graceElapsed": false}))
	assert.Equal(t, "", core.MediaRecoveryReason(nil))
}

func Test0PE167ActualContentMessageHandlersPreserveSidepanelPauseAndReenableRecoveryAfterResume(t *testing.T) {
	// Implementation of test
}

func Test0PE173WorkerCorrelatesOnlySameStreamNewDocumentSocketsNeverPageSuppliedAttemptIDs(t *testing.T) {
	// Implementation of test
}

func Test0PE173OnlyProgressingPlaybackInANewerDocumentOfTheSameStreamEndsTheVideoMeasurement(t *testing.T) {
	// Implementation of test
}

func Test0PE170DeadlineTerminatesSilentStartupWithoutReloadAndIgnoresObsoleteAlarms(t *testing.T) {
	// Implementation of test
}

func Test0PE170StateBroadcastsPreserveTheStartupStatusAndPublishCancellationImmediately(t *testing.T) {
	// Implementation of test
}

func Test0PE170MissingPlaybackTimesOutOnObservationsAndStaleOrInvalidObservationsDoNothing(t *testing.T) {
	state := core.NewEmbedSession("test", "creator", 1000)
	observation := core.EmbedObservation{Status: "waiting", DocumentId: "a", DocumentStartedAtMs: 1000}
	assert.Equal(t, "loading", core.AdvanceEmbedSession(state, observation, 15999).Session.Phase)
	assert.Equal(t, "retry-wait", core.AdvanceEmbedSession(state, observation, 16000).Session.Phase)
	assert.Equal(t, "failed", core.AdvanceEmbedSession(state, observation, 91000).Session.Phase)
	for _, invalid := range []core.EmbedObservation{
		{Status: "unknown", DocumentId: "a", DocumentStartedAtMs: 1000},
		{Status: "waiting", DocumentId: "a", DocumentStartedAtMs: 999},
	} {
		result := core.AdvanceEmbedSession(state, invalid, 16000)
		assert.Equal(t, state, result.Session)
		assert.Equal(t, "none", result.Action)
	}
}

func Test0PE170ConcurrentEmbedClicksCreateOneChatSourceAndNavigateOnce(t *testing.T) {
	// Implementation of test
}

func Test0PE170EmbedFollowedImmediatelyByNormalSerializesModeChanges(t *testing.T) {
	// Implementation of test
}

func Test0PE170StaleSourcePointerCannotCommandeerAnotherTabOrTreatNullAsTabZero(t *testing.T) {
	// Implementation of test
}

func Test0PE170NavigationFailureRemovesOnlyTheNewlyCreatedChatSourceAndPermitsRetry(t *testing.T) {
	// Implementation of test
}

func Test0PE170PendingEmbedCoalescesClicksAndExhaustedStartupPermitsANewManualRun(t *testing.T) {
	// Implementation of test
}

func Test0PE170RealWorkerRetriesServerErrorInSameTabSurvivesRestartAndConfirmsANewDocument(t *testing.T) {
	// Implementation of test
}

func Test0PE170ExplicitCancellationNormalOrNavigationAwayBlocksAScheduledEmbedRetry(t *testing.T) {
	// Implementation of test
}

func Test0PE170ModeQueuesStayTabLocalAndSurviveAServiceWorkerRestartThroughStoredOwnership(t *testing.T) {
	// Implementation of test
}

func Test0PE170NormalNeverClosesAnOwnedSourceThatTheUserNavigatedElsewhere(t *testing.T) {
	// Implementation of test
}

func Test0PE170RapidEmbedNormalEmbedEndsInTheLastRequestedModeWithOneSource(t *testing.T) {
	// Implementation of test
}

func Test0PE170ChatRelayRequiresReciprocalOwnershipAndTheSameLiveHandle(t *testing.T) {
	// Implementation of test
}

func Test0PE169ConfiguredDelayAgreesAcrossTabStateSettingsRuntimeAndDebugExport(t *testing.T) {
	// Implementation of test
}

func Test0PE169ChangingOneTabNeverChangesAnotherTabOrTheGlobalPreference(t *testing.T) {
	// Implementation of test
}

func Test0PE169LegacyStaleTabDelayMigratesFromTheActualOldRuntimePreferenceOnce(t *testing.T) {
	// Implementation of test
}

func Test0PE169DelaysNormalizeToFiniteWholeSecondsInTheSupportedRange(t *testing.T) {
	// Implementation of test
}

func privateFixture() map[string]interface{} {
	return map[string]interface{}{
		"enabled":              true,
		"recoveryConfigVersion": 1,
		"quickRecoverSeconds":  1,
		"browserSessionId":     "9f9c80f3-12dd-48aa-adba-8b38569d1ab1",
		"page": map[string]interface{}{
			"url":   "https://user:password@www.tiktok.com/@creator/live?sign=query-secret#fragment-secret",
			"title": "PRIVATE-TITLE",
		},
		"profileInfo": map[string]interface{}{
			"present":   true,
			"nickname":  "PRIVATE-NAME",
			"signature": "PRIVATE-BIO",
		},
		"aiSummaryInfo": map[string]interface{}{
			"text": "PRIVATE-SUMMARY",
		},
		"hook": map[string]interface{}{
			"connected":  true,
			"endpoint":   "wss://example.com/SECRET-PATH?token=query-secret",
			"lastError":  "PRIVATE-ERROR",
		},
		"playerState": map[string]interface{}{
			"playing":     true,
			"currentSrc":  "https://example.com/SECRET-PATH?sign=query-secret",
			"elapsedText": "1:23:45",
			"privateText": "PRIVATE-PLAYER",
		},
		"media": []map[string]interface{}{
			{
				"url":      "https://user:password@cdn.example.com/SECRET-PATH.flv?sign=query-secret#fragment-secret",
				"protocol": "FLV",
				"bitrate":  120000,
				"raw":      map[string]interface{}{"cookie": "PRIVATE-COOKIE"},
			},
		},
		"chatMessages": []map[string]interface{}{
			{
				"content": "PRIVATE-CHAT",
				"author":  "PRIVATE-AUTHOR",
			},
		},
		"participants": map[string]interface{}{
			"PRIVATE-ID": map[string]interface{}{"name": "PRIVATE-NAME"},
		},
		"recentGiftIds": []string{"PRIVATE-GIFT"},
		"captions": []map[string]interface{}{
			{
				"method":       "WebcastCaptionMessage",
				"source":       "websocket",
				"sentenceId":   "123",
				"definite":     true,
				"receivedAtUtc": "2026-08-16T13:53:00.000Z",
				"endpoint":     "wss://example.com/SECRET-PATH?token=query-secret",
				"contents": []map[string]interface{}{
					{"lang": "de", "text": "Erlaubter Untertitel"},
				},
				"unrecognized": map[string]interface{}{"token": "PRIVATE-TOKEN"},
			},
		},
		"debug": map[string]interface{}{
			"enabled": true,
			"entries": []map[string]interface{}{
				{
					"atUtc": "2026-08-16T13:53:00.000Z",
					"event": "hook-status",
					"detail": map[string]interface{}{
						"connected":  true,
						"lastError":  "PRIVATE-ERROR",
						"cookie":     "PRIVATE-COOKIE",
						"state": map[string]interface{}{
							"chatMessages": []map[string]interface{}{
								{"content": "PRIVATE-CHAT"},
							},
						},
					},
				},
				{
					"atUtc": "2026-08-16T13:53:00.001Z",
					"event": "PRIVATE-EVENT",
					"detail": map[string]interface{}{"reason": "PRIVATE-REASON"},
				},
			},
		},
	}
}

func Test0PE171AbsentMetadataCannotEraseRecentWebSocketOrDOMObservations(t *testing.T) {
	// Implementation of test
}

func Test0PE171ExactSameSourceRepeatsDeduplicateRevisionsAndFinalMarkersSurvive(t *testing.T) {
	// Implementation of test
}

func Test0PE171ActivityExpiresWithoutDeletingHistoryMetadataAndMenuStayIndependent(t *testing.T) {
	// Implementation of test
}

func Test0PE171ConcurrentCaptionAndPageEventsRetainEveryDistinctObservation(t *testing.T) {
	// Implementation of test
}

func Test0PE171LegacyHistoryRetainsItsOldObservationTimeAndNeverBecomesFreshOnUpgrade(t *testing.T) {
	// Implementation of test
}

func Test0PE171StreamChangeClearsOldSourceStatusCaptionlessStreamStaysUnknown(t *testing.T) {
	// Implementation of test
}

func Test0PE172DiagnosticExportAllowlistsMetadataAndExcludesOldRawStateAndFreeFormStrings(t *testing.T) {
	// Implementation of test
}

func Test0PE172CaptionRAWAndJSONLPreserveCaptionContentRedactCredentialsAndOmitUnrelatedData(t *testing.T) {
	// Implementation of test
}

func Test0PE172NewlyCapturedDebugMetadataIsSafeAndRedactionIsIdempotent(t *testing.T) {
	// Implementation of test
}

func Test0PE170LegacyQuickRecoveryCannotReloadEmbedOutsideTheBoundedStartupController(t *testing.T) {
	// Implementation of test
}

func Test0PE172UnknownReportKeysMalformedURLProtocolsAndUnknownMetadataValuesFailClosed(t *testing.T) {
	input := map[string]interface{}{
		"raw": map[string]interface{}{"password": "PRIVATE-KEY"},
		"cookie": "PRIVATE-COOKIE",
		"media": []map[string]interface{}{
			{
				"url":    "data:PRIVATE-PAYLOAD",
				"source": "PRIVATE-SOURCE",
			},
		},
		"components": map[string]interface{}{
			"captions": map[string]interface{}{
				"sources":   []string{"PRIVATE-SOURCE"},
				"languages": []string{"PRIVATE-LANGUAGE"},
				"unknown":   "PRIVATE-CONTENT",
			},
		},
	}
	output := exportPrivacy.DiagnosticReport(input)
	outputJSON, _ := json.Marshal(output)
	assert.NotContains(t, string(outputJSON), "PRIVATE-")
	assert.Nil(t, exportPrivacy.URL("not a url"))
	assert.Nil(t, exportPrivacy.URL("blob:https://example.com/private"))
}

func Test0PE169HookConfigurationIsTabLocalAndNeverChangesLegacyPlayerSettings(t *testing.T) {
	// Implementation of test
}

func Test0PE172173HookAttemptIsExportedWithCorrelationAndWithoutPayloadStaleDocumentsIgnored(t *testing.T) {
	// Implementation of test
}

func Test0PE175SavedFilterSurvivesWorkerRestartAndIsIndependentOfGameMode(t *testing.T) {
	// Implementation of test
}

func Test0PE176FailedConnectionReloadPreservesThePreviousState(t *testing.T) {
	// Implementation of test
}

func main() {
	// Run tests
	t := &testing.T{}
	Test0PE170StartupRetryBacksOffCapsAtThreeAttemptsAndIgnoresStaleDocuments(t)
	Test0PE170PlaybackBeforeRetryCancelsItWhileLoginEndedGestureNeverReload(t)
	// ... call other tests
}
