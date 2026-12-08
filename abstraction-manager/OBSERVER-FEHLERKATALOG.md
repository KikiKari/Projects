# Fehlerkatalog

Der Fehlerkatalog dokumentiert die im laufenden Observer-Code definierten Zustände, Prioritäten, Maßnahmen und technischen Hinweise. Priorität 1 ist dringend, 2 hoch, 3 mittel, 4 niedrig. Ein Katalogeintrag belegt weder das Auftreten eines Fehlers noch die automatische Ausführung einer Maßnahme. Unbekannte Zustände bleiben sichtbar und werden untersucht.

## Fehlerzustände, Einordnung und Maßnahmen

| Fehlerzustand | Priorität | Maßnahmenkennung | Technische Einordnung und Vorgehen |
| --- | --- | --- | --- |
| `actions_node20_deprecated` | 3 | `review_action_runtime_upgrade` | Konkreten Lauf und dessen Ergebnis, Action und Version, gemeldete und verwendete Node-Laufzeit sowie Runner-Version ermitteln. Eine kompatible Action-Version anhand der Herstellerdokumentation bestimmen. Befund, Beleg und Handlungsoption dem Ticket zuordnen; Action und Laufstatus nicht pauschal annehmen. |
| `batch_authenticated_delivery_pending` | 2 | `inspect_signed_encrypted_outbox_and_runner` | Gesamtergebnis und Freigaben prüfen; signierte und verschlüsselte Outbox mit demselben Lauf und Versuch erneut zustellen, bis der Runner den Empfang bestätigt. |
| `batch_authenticated_verification_failed` | 2 | `inspect_signature_identity_and_ciphertext` | Signatur, vertrauenswürdige Schlüsselidentität, Lauf, Versuch, Commit, Anfragebindung und Entschlüsselung prüfen; Ergebnis nicht veröffentlichen. Die Rückgabe muss an Anfrage, Lauf, Versuch und Workflow-Commit gebunden und mit den vorgesehenen kryptografischen Schlüsseln geprüft sein. Eine erfolgreiche Verbindung oder ein vorhandenes Artefakt allein belegt keine authentifizierte Gesamtrückgabe. |
| `batch_cleanup_pending` | 3 | `confirm_all_terminal_node_releases` | Terminale Versuche am zugehörigen Node auf Freigabe prüfen; Gesamtergebnis erst nach bestätigten Freigaben bereitstellen. |
| `batch_incomplete` | 3 | `resume_same_attempt_without_resubmission` | Teilaufträge und Freigaben nach Lauf, Versuch und Node abgleichen; übermittelte oder ungeklärte Versuche nicht erneut einreichen. |
| `cancel_failed` | 2 | `inspect_workflow_cancel_permissions_and_retry` | GitHub-Stornierung war nicht bestätigt; Laufstatus, Tokenrechte und API-Erreichbarkeit prüfen und den nächsten Watchdog-Versuch beobachten. |
| `canceled` | 4 | `inspect_cancellation` | Abbruchzeitpunkt und Auslöser anhand verfügbarer Laufdaten prüfen; einen Grund nur bei entsprechendem Nachweis angeben. |
| `cancelled` | 4 | `inspect_cancellation` | Abbruchzeitpunkt und Auslöser anhand verfügbarer Laufdaten prüfen; einen Grund nur bei entsprechendem Nachweis angeben. |
| `catalog_path_collision` | 3 | `preserve_both_content_variants` | Inhalte bei gleichem Pfad vergleichen; abweichende Varianten erhalten statt überschreiben. |
| `container_restart_loop` | 2 | `inspect_restart_policy_and_schedule` | Ein einmaliger Batch beendet sich nach seiner Arbeit regulär; eine dauerhafte Container-Restart-Policy kann ihn dennoch fortlaufend neu starten. Prozessende, zunehmende Neustartabstände, Restart-Policy und eigentlichen Zeitplan abgleichen. Vor einer Änderung aktive und ungeklärte Versuche erhalten. |
| `container_tool_persistence_unverified` | 3 | `inspect_container_image_and_tool_persistence` | Prüfwerkzeuge im Image oder persistenten Laufzeitpfad nach Containerneuerstellung prüfen. Werkzeuge in einem laufenden Container sind nicht automatisch Bestandteil seines Images oder persistenter Volumes. Neustart und Neuerstellung getrennt betrachten; den Werkzeugpfad und das ausführende Dienstkonto der tatsächlichen Ausführung zuordnen. |
| `count_publication_concurrent_updates` | 2 | `inspect_publication_concurrency` | Konkurrierende Git-Updates und Ref-Stand prüfen; Publikation nach Konflikt erneut auf aktuellem Stand ausführen, keine Force-Pushes. |
| `dependabot_alerts_disabled` | 2 | `review_repository_dependabot_alerts_setting` | Repository-Einstellung und Zugriffsrechte für Dependabot prüfen; fehlende Warnungen belegen keine Fehlerfreiheit. |
| `dependabot_api` | 3 | `inspect_dependabot_api` | API-Antwort, Repository-Zugriff und Rate-Limit prüfen; unvollständige Abfrage erneut durchführen. |
| `dependency_update` | 3 | `review_dependency` | Konkretes Paket, Version, Nutzung und kompatible Aktualisierung anhand der Lockdatei prüfen. |
| `dependency_update_required` | 3 | `review_dependency` | Betroffene Abhängigkeit und erforderliche Mindestversion prüfen; gezielt aktualisieren und prüfen. |
| `dependency_vulnerability_critical` | 1 | `inspect_dependency_vulnerability` | Advisory, betroffene Version und Erreichbarkeit unmittelbar prüfen; nachgewiesene kritische Befunde priorisiert eskalieren. |
| `dependency_vulnerability_high` | 2 | `inspect_dependency_vulnerability` | Konkretes Advisory, betroffenes Paket, Version und Erreichbarkeit prüfen; Sicherheitsbefund priorisieren, kein blindes npm audit fix --force. |
| `dependency_vulnerability_moderate` | 3 | `inspect_dependency_vulnerability` | Advisory, betroffene Version und tatsächliche Nutzung prüfen; gezielte kompatible Aktualisierung mit Prüfung vornehmen. |
| `deployment_failure` | 2 | `inspect_deployment` | Deployment, Projekt, Umgebung und Build- beziehungsweise Runtime-Meldung zuordnen; Ursache vor erneutem Deployment prüfen. |
| `filesystem_permission_denied` | 2 | `inspect_path_ownership_and_mounts` | Das ausführende Dienstkonto muss Log- und Arbeitsverzeichnisse anlegen und beschreiben können. Bei PermissionError Existenz, Eigentümer, Rechte und tatsächlich eingebundenes Volume prüfen; fehlende Pfade im Container können vom Host abweichen. Nach Korrektur mit demselben Dienstkonto erneut prüfen. |
| `gateway_batch_health_reporting` | 2 | `retain_batch_health_and_retry_reporting` | Ausstehende Batch-Gesundheitsmeldung anhand gespeicherter Laufidentität erneut zustellen; bei Linear-Fehlern die Beobachtung erhalten. |
| `git_submodule_fetch` | 3 | `inspect_gitlinks_gitmodules_and_build_dependencies` | Gitlinks, .gitmodules, Zugriffsrechte und tatsächlich benötigte Buildabhängigkeiten vergleichen; nur bekannte und für den Build entbehrliche Verweise gezielt ausnehmen. |
| `github_actions_log_unavailable` | 3 | `inspect_log_retention_and_permissions` | HTTP 404 oder 410 beim Archivabruf getrennt dokumentieren; Aufbewahrung, Run-ID und Berechtigung prüfen. Fehlendes Archiv ist weder Erfolg noch Beweis für Löschung. |
| `github_authentication` | 2 | `review_authentication` | Identität, Token-Gültigkeit und notwendige Repository-Rechte prüfen; Schlüsselwerte nicht protokollieren. |
| `http_error` | 3 | `inspect_response` | Status und betroffenen Endpunkt auswerten; Authentifizierung, Limits und temporäre Fehler unterscheiden. |
| `ignored_build` | 4 | `inspect_build_policy` | Build-Einstellungen und konkrete Ignore-Entscheidung prüfen; ein übersprungener Build ist kein fehlgeschlagenes Deployment. |
| `invalid_input` | 3 | `inspect_request` | Fehlerhafte Eingabe anhand des Vertrags und der validierten Pflichtfelder prüfen; vor Wiederholung korrigieren. |
| `job_timeout` | 2 | `inspect_deadline` | Jobstart, Deadline, Warteschlange und Teilaufträge getrennt prüfen; laufende oder ungeklärte Versuche nicht blind wiederholen. |
| `language_behavior_mismatch` | 2 | `compare_behavior_with_source_and_reject_output` | Verhalten des Erzeugnisses anhand desselben Eingabefalls mit der Quelle vergleichen; Abweichung belegen und Ergebnis nicht freigeben. |
| `language_compile_failed` | 2 | `inspect_compiler_diagnostics_and_reject_output` | Compilerdiagnose, Sprache und Version gegen das Erzeugnis prüfen; fehlgeschlagene Übersetzung nicht als kompilierbar ausweisen. |
| `language_compiler_unavailable` | 3 | `inspect_language_toolchain_and_leave_compile_unverified` | Ausführende Umgebung und zielsprachenspezifischen Compiler prüfen; fehlenden Compiler getrennt von Parser und Verhalten als ungeprüft ausweisen. |
| `language_css_render_unverified` | 3 | `compare_css_render_in_supported_browser` | Stilhaltige HTML-Quelle und CSS-Erzeugnis im geeigneten Browser mit denselben Bedingungen vergleichen; Parsererfolg allein belegt keine gleiche Darstellung. Eine bestandene CSS-Syntaxprüfung belegt weder übereinstimmende Darstellung noch korrektes Verhalten. Quellmarkup und Stilinformationen berücksichtigen und die tatsächliche Darstellung getrennt von der Parserprüfung bewerten. |
| `language_syntax_validation_failed` | 3 | `inspect_language_syntax_validation` | Sprache, Prüfer, Erzeugniskennung, Diagnose und gegebenenfalls Zeile zuordnen. Nur eindeutig zugeordnete Dateien lesen und einen begrenzten, bereinigten Ausschnitt oder eine Codereferenz sowie eine Handlungsoption im Triage-Ticket festhalten. Fehlende Angaben benennen. JavaScript: Prüferausgabe und Zeile prüfen. PowerShell: `ScriptBlock.Create`-Ausnahme, `InnerException` und Parserfehler erfassen. Perl: nicht erkanntes Zeichen, Kodierung und Fehlerumgebung unterscheiden. Eine Syntaxdiagnose belegt weder Kompilierbarkeit noch korrektes Verhalten. |
| `linear_action_summary_changed` | 2 | `retain_event_and_retry_after_concurrent_change` | Die Actions-Zusammenfassung wurde zwischen Lesen und geplanter Ergänzung verändert. Vorhandenen Inhalt erhalten, Ereignis nicht als zugestellt markieren und spätere Wiederaufnahme anhand des aktuellen Inhalts durchführen. |
| `linear_action_summary_content_mismatch` | 2 | `retain_event_and_review_summary_content` | Ein Ereignismarker ist vorhanden, aber der vollständige zugehörige Ereignisinhalt stimmt nicht überein oder der Marker ist mehrfach vorhanden. Keine erfolgreiche Zustellung annehmen und keine Einzelbefunde archivieren; Inhalt anhand der gespeicherten Outbox-Daten behandeln. |
| `linear_action_summary_readback_mismatch` | 2 | `retain_event_and_retry_exact_issue_readback` | Die konkret angesprochene Sammeltriage liefert nicht den erwarteten vollständigen Inhalt oder Status zurück. Ereignis in der Outbox belassen; keine zugehörigen Einzelbefunde archivieren. Dieselbe Issue-Identität und denselben Ereignismarker bei der Wiederaufnahme verwenden. |
| `linear_action_summary_state_mismatch` | 2 | `retain_event_and_review_summary_state` | Eine vorhandene Actions-Zusammenfassung hat eine abweichende Identität oder steht nicht in der erwarteten Triage. Keine automatische Aktualisierung und keine Archivierung ausführen; Ereignis erhalten und den tatsächlichen Status berücksichtigen. |
| `linear_duplicate_archive_pending` | 2 | `retain_duplicate_and_retry_after_confirmation` | Nur bestätigte Dubletten nach erfolgreichem Sammeltriage-Readback archivieren; fehlgeschlagene Archivierung später erneut prüfen. |
| `linear_duplicate_metadata_changed` | 3 | `retain_issue_and_review_manually` | Änderungen an Status, Priorität oder Zuständigkeit respektieren und Issue zur manuellen Prüfung erhalten. |
| `linear_invalid_input` | 2 | `inspect_linear_mutation_and_state` | Mutation, gültigen Workflowstatus und Pflichtfelder prüfen; keine unbestätigte Statusänderung behaupten. |
| `linear_issue_index` | 3 | `resume_linear_issue_catalog_scan` | Indexseite und gespeicherten Cursor wiederaufnehmen; unvollständige Scans nicht als vollständigen Index markieren. |
| `linear_permission` | 2 | `review_linear_token_team_and_project_access` | Verwendete Identität sowie Team-, Projekt- und Statuszugriff prüfen; Tokenwerte niemals ausgeben. |
| `linear_rate_limit` | 3 | `retry_linear_after_backoff` | Rate-Limit und Retry-After prüfen; erneute Zustellung mit Backoff und derselben stabilen Kennung, keine doppelten Issues anlegen. |
| `linear_report` | 3 | `inspect_linear_failure` | Ausstehende Einzelbefunde in der Outbox erhalten und mit deterministischer Issue-Kennung erneut zustellen. |
| `linear_run_triage_pending` | 2 | `retain_findings_and_retry_verified_run_summary` | Zusammenführung nach Actions-Lauf und Versuch ausstehend: Herkunft, Priorität und unveränderte Einzelbefunde prüfen; erst nach bestätigter Zusammenfassung archivieren. Bei API-Fehlern oder Änderungen erhalten und erneut prüfen. |
| `linear_summary_content_mismatch` | 2 | `retain_outbox_and_review_existing_summary` | Bestehende Sammeltriage und gespeicherte Ereignisse vergleichen; Outbox und Dubletten erhalten. |
| `linear_summary_delivery_pending` | 2 | `retry_same_marker_then_verify_readback` | Stabile Sammeltriage-Kennung nach API-Fehler erneut abfragen und Inhalt bestätigen, bevor die Outbox abgeschlossen wird. |
| `linear_triage_monitor` | 3 | `inspect_linear_triage_access` | Triage-Zugriff und Seitennavigation prüfen; der letzte vollständige Snapshot bleibt bei Abfragefehlern erhalten. |
| `linear_triage_state_unavailable` | 2 | `review_team_triage_configuration` | Eindeutigen Triage-Status des Teams prüfen; bei fehlender oder mehrdeutiger Zuordnung kein Issue im falschen Status anlegen. |
| `linear_triage_summary` | 2 | `retry_summary_without_archiving` | Sammeltriage aus Outbox erneut zustellen; Dubletten erst nach Lesebestätigung archivieren. |
| `linear_unknown` | 3 | `inspect_linear_response_without_secrets` | GraphQL- und Transportfehler getrennt diagnostizieren; keine Antworttexte mit Geheimnissen speichern. |
| `linear_usage_limit` | 2 | `review_linear_issue_limit_and_plan` | Issue- und Tarifgrenze in Linear prüfen; Zusammenfassungen in der Outbox behalten und nach verfügbaren Kapazitäten erneut zustellen. Archivierung ist kein garantierter Tarif-Reset. |
| `manager_validation_monitor` | 3 | `inspect_manager_log_access_and_scan` | Manager-Logzugriff und Scan prüfen; unvollständige Auswertung nicht als fehlerfrei bewerten. |
| `node_attempt_identity_mismatch` | 2 | `inspect_node_identity_without_resubmission` | Zurückgegebene Identität stimmt nicht mit dem gespeicherten Versuch überein; keine Neuzuordnung aus dieser Meldung ableiten. |
| `node_attempt_not_in_memory` | 2 | `query_same_attempt_without_resubmission` | Node kennt die Versuchskennung aktuell nicht. Dies beweist weder eine Ablehnung noch einen Neustart; denselben Versuch untersuchen und nicht blind erneut übermitteln. |
| `node_attempt_pending` | 4 | `query_same_attempt_without_resubmission` | Die Beobachtungsfrist ist abgelaufen; der Auftrag kann weiterlaufen. Status mit derselben Versuchskennung abfragen. |
| `node_attempt_submitted` | 4 | `query_same_attempt_without_resubmission` | Versuch wurde beansprucht oder übermittelt; denselben Versuch abfragen, nicht neu zuweisen oder blind erneut senden. |
| `node_attempt_unknown` | 2 | `query_same_attempt_without_resubmission` | Ausgang der Übermittlung ungeklärt; denselben Versuch am ursprünglichen Node klären und nicht erneut zuweisen. Nach einer unterbrochenen Verbindung ausschließlich denselben Auftrag und Versuch auf dem ursprünglich zugeordneten Gerät nach seinem Status abfragen. Ohne bestätigte Identität und Abschluss keinen erneuten Versand und keine erneute Zuweisung durchführen. |
| `node_gateway_request_failed` | 2 | `inspect_gateway_and_query_same_attempt` | Gateway-Anfrage fehlgeschlagen; die Annahme durch den Node kann dennoch erfolgt sein. Identischen Versuch abfragen. |
| `node_invoke_timeout` | 3 | `query_same_attempt` | Node-Aufruf endete mit Timeout; bestehenden Versuch abfragen und nicht blind erneut übermitteln. |
| `node_pending_blocked` | 2 | `inspect_node_provider_and_reassign_unclaimed_jobs` | Aufträge warten auf einem Node mit bestätigtem Provider-, Authentifizierungs- oder Berechtigungsfehler; nie beanspruchte Aufträge auf geeignete verfügbare Nodes mit Reserve verteilen. |
| `node_pending_imbalanced` | 3 | `rebalance_unclaimed_jobs_on_verified_nodes` | Wartende unbeanspruchte Aufträge unter frisch geprüften verfügbaren Nodes nach Speicherreserve und erlaubter Quellengewichtung verteilen. Bereits übermittelte und ungeklärte Versuche behalten ihre Identität und ihren Node. |
| `node_pending_no_eligible_target` | 2 | `inspect_node_identity_availability_and_capacity` | Kein geeigneter Node mit geprüfter Identität, Verfügbarkeit, Reserve und erforderlichem Vertrag verfügbar; pending erhalten und später erneut prüfen. |
| `node_pending_reassigned` | 4 | `monitor_new_node_and_preserve_attempt_identity` | Noch nicht beanspruchter Auftrag auf geprüften Node umgestellt; Versuch und Quellenidentität beibehalten und weitere Bearbeitung überwachen. |
| `node_pending_reassignment_failed` | 2 | `retain_pending_and_retry_assignment` | Neuzuordnung nicht bestätigt; gespeicherten Auftrag und Integrität erhalten, Fehler prüfen und später erneut versuchen. |
| `node_pending_rebalance_unavailable` | 2 | `retain_assignments_and_retry_node_verification` | Geräteidentität, Verbindung und aktuelle Speicherreserve sind nicht vollständig bestätigt. Aufträge und ihren bisherigen Zustand erhalten und bei späterem Abgleich erneut prüfen. |
| `node_process_restarted` | 2 | `reconcile_original_attempt_without_resubmission` | Ein zuvor laufender Versuch wurde nach Prozessneustart als unbekannt wiederhergestellt. Ohne bestätigten Abschluss nicht blind erneut starten. |
| `node_release_pending` | 3 | `confirm_same_attempt_release` | Terminaler Versuch wartet auf bestätigte Node-Freigabe; denselben Versuch nachverfolgen, bevor die Gesamtrückgabe als bereit gilt. |
| `node_storage_reserve_unverified` | 2 | `inspect_node_identity_and_free_space` | Aktuellen gerätegebundenen Speicherstatus vor Node-Auswahl prüfen. Für die Entscheidung den freien Speicher am tatsächlich gebundenen Gerät und betroffenen Dateisystem ermitteln; Hostwerte belegen nicht die Kapazität eines Containers oder Volumes. Ohne aktuelle Zuordnung und erforderliche Reserve bleibt der Node für neue Aufträge ausgeschlossen. |
| `node_translation_command_unavailable` | 2 | `inspect_node_plugin_capability` | Gerätebindung, Pluginfähigkeit und Kommando auf dem konkreten Node prüfen. Eine verbundene Node-Sitzung allein beweist keine Unterstützung des Übersetzungskommandos. Plattform, Plugin-Host, Gerätebindung, Laufzeit und registriertes Kommando müssen zur konkreten Ausführung zusammenpassen. |
| `node_unknown` | 3 | `query_same_attempt` | Den ursprünglichen Versuch und seine Node-Bindung prüfen; bei ungeklärtem Ergebnis keinen weiteren Versuch auslösen. |
| `npm_install_scripts` | 3 | `inspect_configuration` | Paket und Installationsskript anhand von Lockdatei und Herkunft prüfen; nicht pauschal freigeben. |
| `npm_unknown_config` | 4 | `inspect_configuration` | Die konkret benannte npm-Umgebungsvariable und unterstützte npm-Konfiguration prüfen; Auswirkungen und Buildstatus getrennt bewerten. |
| `observer_sigterm` | 2 | `inspect_process_supervisor_and_preserve_batch_state` | Signalempfang und vorhandene Supervisor- oder Exec-Aufzeichnungen zeitlich abgleichen; ohne Beleg keinen Signalgeber behaupten. |
| `observer_stale_running` | 2 | `inspect_process_and_reconcile_abandoned_run` | Erst nach exklusiver Observer-Sperre verwaiste running-Belege als interrupted kennzeichnen. Beobachtungszeit getrennt speichern; unbekannten Endzeitpunkt und Signalgeber nicht erfinden. Laufende Arbeit und bestehende Versuche erhalten. |
| `observer_wakeup_failed` | 2 | `inspect_observer_wakeup_and_systemd` | Observer konnte für einen aktiven Batch nicht geweckt werden; User-Service, Gateway und nächste Watchdog-Ausführung prüfen. |
| `partial` | 3 | `inspect_failed_components` | Erfolgreiche und fehlgeschlagene Komponenten getrennt ausweisen; nur offene und sicher wiederaufnehmbare Arbeit fortsetzen. |
| `payment_required` | 2 | `review_billing` | Definitive Abrechnungsantwort des verwendeten Providers dem betroffenen Node und Versuch zuordnen; Tarif, Guthaben und Zugang prüfen. Fehlgeschlagene Versuche bleiben dokumentiert; nur noch nicht beanspruchte pending-Aufträge dürfen nach Identitäts-, Verfügbarkeits- und Kapazitätsprüfung auf geeignete Nodes verteilt werden. Nach einer neueren positiven Gateway-Guthabenprüfung darf höchstens ein unbeanspruchter Auftrag je geprüften Node laufen; die Gateway-Prüfung belegt nicht, dass Node-Zugangsdaten identisch sind. Ein neuer Billing-Fehler sperrt den Node erneut. |
| `permission` | 2 | `review_permission` | Betroffene Identität und Ressource sowie die erforderlichen Rechte prüfen; keine Zugangsdaten ausgeben. |
| `permission_denied` | 2 | `review_permission` | Betroffene Identität und Ressource sowie die erforderlichen Rechte prüfen; keine Zugangsdaten ausgeben. |
| `provider_authentication` | 2 | `review_authentication` | Provider und verwendete Identität prüfen; Schlüsselstatus und Konfiguration überprüfen, ohne Geheimnisse offenzulegen. |
| `provider_billing` | 2 | `review_billing` | Definitive Abrechnungsantwort des verwendeten Providers dem betroffenen Node und Versuch zuordnen; Tarif, Guthaben und Zugang prüfen. Fehlgeschlagene Versuche bleiben dokumentiert; nur noch nicht beanspruchte pending-Aufträge dürfen nach Identitäts-, Verfügbarkeits- und Kapazitätsprüfung auf geeignete Nodes verteilt werden. Nach einer neueren positiven Gateway-Guthabenprüfung darf höchstens ein unbeanspruchter Auftrag je geprüften Node laufen; die Gateway-Prüfung belegt nicht, dass Node-Zugangsdaten identisch sind. Ein neuer Billing-Fehler sperrt den Node erneut. |
| `provider_billing_limit` | 2 | `review_billing` | Definitive Abrechnungsantwort des verwendeten Providers dem betroffenen Node und Versuch zuordnen; Tarif, Guthaben und Zugang prüfen. Fehlgeschlagene Versuche bleiben dokumentiert; nur noch nicht beanspruchte pending-Aufträge dürfen nach Identitäts-, Verfügbarkeits- und Kapazitätsprüfung auf geeignete Nodes verteilt werden. Nach einer neueren positiven Gateway-Guthabenprüfung darf höchstens ein unbeanspruchter Auftrag je geprüften Node laufen; die Gateway-Prüfung belegt nicht, dass Node-Zugangsdaten identisch sind. Ein neuer Billing-Fehler sperrt den Node erneut. |
| `provider_credential_invalid` | 2 | `review_authentication` | Provider, Authentifizierungsformat und Secret-Bereitstellung des tatsächlich ausführenden Prozesses prüfen. Ein gesetzter Wert kann ungültig oder für einen anderen Anbieter bestimmt sein. Schlüsselwerte nicht protokollieren; eine Formatprüfung allein beweist weder Gültigkeit noch Guthaben. |
| `provider_empty_content` | 3 | `inspect_response` | Leere Modellantwort und Abschlussgrund prüfen; Ergebnis nicht als gültige Übersetzung übernehmen. |
| `provider_gateway_credit_check_unavailable` | 3 | `inspect_gateway_openrouter_credit_access` | Guthabenabruf des Gateway-Zugangs nicht zuverlässig möglich; Zugriff und Providerantwort prüfen. Fehlende Daten nicht als verfügbares oder erschöpftes Guthaben auslegen. |
| `provider_gateway_credit_exhausted` | 2 | `review_gateway_openrouter_account_credits` | Der autorisierte Guthabenabruf für den Gateway-Zugang weist kein positives Restguthaben aus. Kontoguthaben und Tarif prüfen; daraus nicht ohne Zugangsnachweis auf andere Nodes schließen. |
| `provider_http_error` | 3 | `inspect_response` | Provider-Status und Fehlerkategorie prüfen; Abrechnung, Rechte, Rate-Limit und Serverfehler getrennt behandeln. |
| `provider_incomplete_finish` | 3 | `inspect_response` | Abschlussgrund und Tokenbegrenzung prüfen; unvollständige Ausgabe nicht als fertige Übersetzung übernehmen. |
| `provider_invalid_json` | 3 | `inspect_response` | Strukturierte Antwort gegen das vereinbarte Schema prüfen; fehlerhafte Ausgabe zurückweisen. |
| `provider_invalid_request` | 3 | `inspect_request` | Anfrageparameter, Modell und unterstütztes Format prüfen; ungültige Anfragen vor erneutem Senden korrigieren. |
| `provider_invalid_response` | 3 | `inspect_response` | Provider, Antwortstruktur, Abschlussgrund und fehlende Felder getrennt diagnostizieren; keine ungültige Übersetzung veröffentlichen. |
| `provider_missing_auth_header` | 2 | `review_authentication` | HTTP 401 mit Hinweis auf fehlenden Authentifizierungsheader kann auf einen leeren Bearer-Wert hindeuten. Secret-Bereitstellung und Dienstkonto sowie die Existenz eines nichtleeren Headers prüfen, ohne den Wert auszugeben. Ein beendeter Lauf ohne erzeugte Übersetzung gilt dadurch nicht als fachlicher Erfolg. |
| `provider_missing_fields` | 3 | `inspect_response` | Die konkret fehlenden Pflichtfelder gegen das Antwortschema prüfen; unvollständiges Ergebnis zurückweisen. |
| `provider_model_unavailable` | 3 | `inspect_model` | Modellkennung, Providerzugang und Verfügbarkeit prüfen; konfigurierte zulässige Alternativen beachten. |
| `provider_multiple_failures` | 2 | `inspect_distinct_provider_failures` | Im vorhandenen Katalog ist für diesen Zustand kein gesonderter technischer Hinweis hinterlegt; anhand von Zustand, Quelle und Maßnahmenkennung untersuchen. |
| `provider_permission` | 2 | `review_permission` | Providerberechtigungen und Modellzugriff der verwendeten Identität prüfen; keine pauschale Wiederholung. |
| `provider_privacy_restriction` | 2 | `inspect_provider_privacy_settings` | Provider- und Kontoeinstellungen prüfen, wenn Anbieter aufgrund einer Datenschutzvorgabe ausgeschlossen werden. Eine Meldung, dass alle Anbieter ignoriert wurden, kann auf Anbieter- oder Datenschutzbeschränkungen hinweisen. Konfiguration und verfügbare Modellroute des verwendeten Kontos prüfen; kein leeres Ergebnis als erfolgreiche Übersetzung behandeln. |
| `provider_rate_limit` | 3 | `retry_after_backoff` | Provider, betroffenen Endpunkt und Rückmeldung prüfen; Retry-After beachten und zeitlich begrenzt mit Backoff wiederholen. Ein Signaturtreffer allein beweist keinen aktuellen Vorfall. |
| `provider_response_too_large` | 3 | `inspect_response` | Antwortgröße und Grenzwert prüfen; Ausgabe nicht unvollständig als gültig übernehmen. |
| `provider_server_error` | 3 | `retry_after_backoff` | Providerstatus und temporären Serverfehler prüfen; begrenzte Wiederholung mit Backoff und bestehender Versuchsidentität. |
| `provider_timeout` | 3 | `inspect_and_retry` | Ausgang des ursprünglichen Versuchs am zuständigen Node klären; ungeklärte Übermittlungen nicht doppelt ausführen. |
| `provider_transport` | 3 | `inspect_and_retry` | Transportweg und konkrete Netzantwort prüfen; unbekannten Ausführungszustand am ursprünglichen Node abfragen. |
| `provider_usage_limit` | 2 | `wait_for_quota_or_review_plan` | Providerkontingent und Rücksetzzeit prüfen; Wiederaufnahme nach verfügbarer Kapazität und Identitätsprüfung. |
| `rate_limit` | 3 | `retry_after_backoff` | Betroffenen Dienst und Retry-After prüfen; begrenzte Wiederholung mit Backoff. |
| `rate_limited` | 3 | `retry_after_backoff` | Betroffenen Dienst und Retry-After prüfen; begrenzte Wiederholung mit Backoff. |
| `runner_result_deadline_exceeded` | 2 | `inspect_batch_progress_releases_and_runner_deadline` | Runner hat bis zur Deadline kein authentifiziertes Gesamtergebnis erhalten. Anzahl Abfragen und Transportfehler separat auswerten; terminale Teilaufträge, Node-Freigaben und unknown-Versuche prüfen. Keine erneute Übermittlung ungeklärter Versuche und keine Annahme, dass fehlende Transportfehler eine vollständige Rückgabe belegen. |
| `runner_start_deadline_exceeded` | 2 | `inspect_queue_delay_and_schedule` | Lauf hat vor Beginn die Empfangsfrist verbraucht; vor Node-Übermittlung abbrechen. GitHub-Warteschlange und gleichzeitige Workflows prüfen. |
| `session_claim_owned` | 4 | `inspect_existing_session_claim` | Eine Sitzung hält den Claim bereits; aktuellen Besitzer und Lease prüfen, bevor erneut gearbeitet wird. |
| `source_contains_credentials` | 1 | `exclude_exact_source_and_review_credentials` | Betroffene Quelle vor Übermittlung ausschließen; Fundort und Zugangsdaten ohne Offenlegung untersuchen und gegebenenfalls rotieren. |
| `source_correction_applied` | 3 | `verify_delivery_and_preserve_provenance` | Auslieferung mit beiden Hashes und Regelversion nachweisen; ein Antrag allein belegt keine Ausführung. |
| `source_correction_corrected_hash_mismatch` | 2 | `reject_correction_and_reverify_payload` | Payload verwerfen; korrigierten Inhalt und übermittelten SHA-256-Wert unabhängig neu prüfen. |
| `source_correction_proposed` | 3 | `validate_correction_and_source_identity` | Korrekturregel, Original und resultierenden Inhalt prüfen; vor Anwendung beide SHA-256-Werte nachvollziehbar festhalten. |
| `source_correction_rejected` | 2 | `retain_original_and_investigate_correction` | Korrektur nicht anwenden; Original erhalten und Regel beziehungsweise Vertragsfehler prüfen. |
| `source_correction_source_hash_mismatch` | 2 | `reject_correction_and_reverify_original` | Quelltext und Original-SHA-256 stimmen nicht überein; Auftrag zurückweisen und ursprüngliche Quelle erneut prüfen. |
| `source_correction_transport_unverified` | 2 | `retain_original_and_verify_node_protocol` | Keine korrigierte Payload über einen ungeprüften Vertrag senden; Node-Version und Zwei-Hash-Prüfung nachweisen. |
| `source_correction_unchanged` | 4 | `retain_original_source_identity` | Keine Korrektur erforderlich; unveränderte Quelle mit ursprünglichem Integritätsnachweis weiterreichen. |
| `source_correction_unsupported` | 3 | `retain_original_and_review_correction` | Regel oder Vertrag am Ziel nicht verfügbar; Original erhalten und kompatible Verarbeitung prüfen. |
| `source_correction_validated` | 3 | `record_original_and_corrected_digests` | Originalhash, korrigierten Inhalt und dessen Hash unabhängig prüfen; Korrekturregel und Version vor Übermittlung nachvollziehbar speichern. Ohne unterstützten Node-Vertrag Original beibehalten. |
| `source_empty` | 4 | `exclude_empty_source` | Nach Integritätsprüfung leere oder ausschließlich aus Leerraum bestehende Quelldatei vor Node-Übermittlung ausschließen; bei geänderter Quelle erneut prüfen. |
| `source_invalid_utf8` | 3 | `exclude_invalid_utf8_source` | Kodierung anhand der Quelle prüfen; ungültige UTF-8-Eingabe nicht als gültige Textquelle übertragen. |
| `source_inventory_missing` | 2 | `inspect_source_and_repository_mounts` | Wenn Skriptverzeichnisse oder das Ausgabe-Repository fehlen, Laufumgebung, Mounts, Arbeitsverzeichnis, Branch und verfügbare Quellbestände prüfen. Ein erfolgreich gestarteter Container mit leerem Inventar belegt keine Verarbeitung; Inventarzahlen und verfügbare Quellen nach Wiederherstellung erneut prüfen. |
| `source_target_ineligible` | 4 | `exclude_ineligible_target` | Quelltyp und Zielsprachenregeln prüfen; ausgeschlossene Kombination nicht automatisch übersetzen. Die Quellsprache wird nicht auf sich selbst abgebildet. CSS als Ziel nur für HTML mit vorhandenen Stilinformationen auswählen; allgemeine Skriptlogik nicht als CSS-Auftrag einplanen. Ausschluss und Quellidentität nachvollziehbar halten. |
| `source_too_large` | 3 | `exclude_oversized_source` | Größe und Vertragslimit vergleichen; Quelle nicht stillschweigend abschneiden. |
| `sync_branch_diverged` | 2 | `inspect_branch_divergence_without_force` | Lokalen und Remote-Stand sowie Arbeitsänderungen prüfen; keine Force-Synchronisation. Vor einer Veröffentlichung Checkout, Remote, Branch, lokale Änderungen und Commit-Abstammung berücksichtigen. Bei divergierten Ständen lokale Arbeit erhalten und ohne erzwungenen Push oder Reset zusammenführen; erkannte Zugangsdaten nicht veröffentlichen. |
| `syntax_checker_missing_dependency` | 3 | `inspect_validator_environment` | Fehlendes Modul und Prüfumgebung sprachabhängig zuordnen; Modulnamen und Quellen sowie passende Paketverwaltung im Triage-Ticket festhalten. Perl 5: @INC, cpanfile und CPAN/MetaCPAN prüfen; JavaScript: package.json und Lockdatei; Python: Interpreter, Umgebung und Abhängigkeiten; Raku: META6.json und zef; PowerShell: PSModulePath und freigegebenes Repository. Keine automatische Installation. Bis zur erneuten erfolgreichen Prüfung bleibt das Erzeugnis ungeprüft; ein fehlendes Modul ist kein Syntaxfehler. |
| `translation_length_mismatch` | 3 | `compare_length_with_source` | Den Umfang des Ergebnisses im Verhältnis zur konkreten Quelle und Aufgabe bewerten. Eine starre Mindestzeilenzahl kann eine treue Portierung kurzer Aufrufer verwerfen; kurze Ausgabe allein ist weder Erfolgs- noch Fehlernachweis. Syntax und Verhalten gesondert prüfen. |
| `translation_placeholder_new` | 2 | `compare_placeholder_markers_with_source` | Platzhaltermarker im Ergebnis mit der konkreten Quelle vergleichen: Bereits im Original vorhandene Vorlagentexte allein sind kein neu eingefügter Platzhalter. Neu auftretende TODO- oder Implementierungsrümpfe separat prüfen; Herkunft und geprüfte Fassung beibehalten. |
| `translation_stub_generated` | 2 | `inspect_translation_completeness` | Ein Ergebnis aus Shebang, auskommentiertem Quelltext und TODO-Rumpf ist keine vollständige Übersetzung. Tatsächlichen Modellaufruf, Herkunft, Zielsprache, Platzhalter und ausführbare Implementierung prüfen; die Existenz einer Datei oder Statusmeldung genügt nicht. |
| `transport_error` | 3 | `inspect_and_retry` | Transportweg und konkrete Netzantwort prüfen; unbekannten Ausführungszustand am ursprünglichen Node abfragen. |
| `unknown` | 3 | `investigate_unknown` | Zustand anhand vorhandener eindeutiger Evidenz nachverfolgen; weder Erfolg noch Fehlerursache unterstellen. |
| `usage_limit` | 2 | `wait_for_quota_or_review_plan` | Betroffenen Dienst, Kontingent und Rücksetzzeit ermitteln; ausstehende Arbeit dauerhaft erhalten. |
| `validation_tool_unavailable` | 2 | `inspect_node_validator_installation` | Prüfende Komponente, Dienstkonto und tatsächlich verwendeten Interpreter ermitteln; bei zentraler Gateway-Prüfung das konfigurierte Parser-PYTHONPATH und den Grammatik-Cache prüfen. Für Java, C, C++, PHP, F# und CSS die jeweilige Grammatik laden; Parser-Syntaxprüfung, Compilerprüfung und fachliches Verhalten getrennt bewerten. Fehlende oder nicht ausführbare Prüfung ist kein Erfolg. |
| `vercel_build_events_empty` | 4 | `inspect_deployment_state_and_log_availability` | Leere Build-Ereignisliste mit Deploymentstatus und Aufbewahrung abgleichen; keinen erfolgreichen oder fehlerfreien Build daraus ableiten. |
| `vercel_deployment_rate_limited` | 3 | `retry_vercel_after_backoff` | Vercel-Projekt, Deployment und Anbieterantwort zuordnen; Rate-Limit und Retry-After beachten. Anfragen mit begrenztem Backoff wiederholen und bestehende Deployment-Identität beibehalten. Einen Commitstatus-Hinweis anhand der Anbieterantwort einordnen. |
| `vercel_runtime_credentials_missing` | 2 | `inspect_runtime_credentials_and_project_access` | Für die Runtime-Abfrage fehlen verwendbare Zugangsdaten. Bereitstellung und Projektzugriff prüfen; den Zeitraum ohne Daten als ungeprüft behandeln. |
| `vercel_runtime_error` | 2 | `inspect_runtime_error_in_vercel` | Fehlerhafte Runtime-Ereignisse im zugehörigen Projekt prüfen; keine Rohmeldungen oder Secrets im Issue speichern. |
| `vercel_runtime_invalid_response` | 2 | `inspect_runtime_response_format_and_cli` | Die Runtime-Antwort entspricht nicht dem erwarteten strukturierten Format oder enthält keine vollständige Zusammenfassung. CLI-Version und Antwortformat prüfen; unlesbare Daten nicht als leere erfolgreiche Abfrage werten. |
| `vercel_runtime_partial` | 2 | `retain_runtime_gap_and_resume_collection` | Mindestens eine weitere Runtime-Seite konnte nicht gelesen werden. Bereits erfasste Werte sind unvollständig; fehlenden Zeitraum und Cursor berücksichtigen und die Abfrage erneut durchführen. |
| `vercel_runtime_retention_limited` | 4 | `inspect_plan_retention_and_external_log_export` | Tarifabhängige Aufbewahrung beachten; für die Auswertung vorhandenen externen Export heranziehen. Fehlende Runtime-Daten nicht als Fehlerfreiheit werten. |
| `vercel_runtime_truncated` | 3 | `resume_runtime_pagination` | Seitenlimit erreicht; restliche Daten über Cursor nachverfolgen und Lücken dokumentieren. |
| `vercel_runtime_unavailable` | 2 | `inspect_runtime_cli_auth_and_access` | CLI-Verfügbarkeit, Token und Projektzugriff prüfen; fehlende Daten nicht als fehlerfrei werten. |
| `watchdog_github_auth_unavailable` | 2 | `inspect_github_actions_credentials_and_permissions` | GitHub-Zugang oder Actions-Berechtigung für den Watchdog nicht verfügbar. Aktive Läufe bleiben hinsichtlich Frist und Stornierung ungeprüft; Zugriff wiederherstellen und denselben Workflow erneut erfassen. |
| `watchdog_github_response_invalid` | 2 | `inspect_github_actions_response_schema` | GitHub lieferte keine auswertbare Workflow- oder Jobliste. Abfrage und Antwortschema prüfen; fehlende Daten nicht als leere Liste oder Erfolg interpretieren. |
| `watchdog_job_inspection_unavailable` | 2 | `inspect_github_actions_api_access` | GitHub-Actions-Jobabfrage fehlgeschlagen; Authentifizierung, Rechte, Limit und Netzwerk prüfen. Keine fehlende Warnung als Erfolg werten. |
| `watchdog_pagination_incomplete` | 2 | `resume_github_actions_pagination` | Die Seitennavigation der Workflow- oder Jobabfrage wurde nicht vollständig abgeschlossen. Fehlende Seiten erneut abrufen; eine unvollständige Erfassung nicht als vollständige Überwachung ausweisen. |
| `watchdog_unavailable` | 2 | `inspect_watchdog_execution_and_github_access` | Die Watchdog-Ausführung oder GitHub-Abfrage ist fehlgeschlagen. Prozess, Netzwerk und Zugang ohne Ausgabe von Zugangsdaten untersuchen; Fristen bis zur Wiederaufnahme als ungeprüft behandeln. |
| `worker_capacity` | 3 | `inspect_node_capacity_and_retry_confirmed_rejection` | Der Node hat den Versuch vor dem Start wegen belegter Kapazität ausdrücklich abgelehnt. Ablehnung und Freigabe anhand der Versuchskennung bestätigen; keine Aussage über andere Versuche ableiten. |
| `worker_credential_missing` | 2 | `review_authentication` | Node-Konfiguration und Zugriff auf den vorgesehenen Provider prüfen; keine Secrets in Logs ausgeben. |
| `worker_exit_nonzero` | 3 | `inspect_worker` | Exitstatus und zugehörige sichere Worker-Diagnose auswerten; Ergebnis nicht als erfolgreich markieren. |
| `worker_external_model_unavailable` | 2 | `review_worker_model_selection` | Für einen reinen Worker ist kein externes Modell ausgewählt. Modellvorgabe und Node-Zuordnung prüfen; keine lokale Modellverfügbarkeit voraussetzen. |
| `worker_failed` | 3 | `inspect_worker` | Konkrete Fehlerkategorie und gespeicherten Versuch prüfen; Ursachen nicht aus einem generischen Fehler ableiten. |
| `worker_input_or_system` | 3 | `inspect_worker` | Validierte Eingabe und tatsächliche Systemdiagnose unterscheiden; Fehlermeldung ohne Geheimnisse prüfen. |
| `worker_installed_diagnostics_mismatch` | 2 | `compare_installed_worker_and_expected_diagnostics` | Der ausführende Worker meldet einen abweichenden Diagnosevertrag. Geräteidentität, tatsächlichen Startpfad und Dateihash mit der vorgesehenen Fassung abgleichen; die gemeldete Kennung allein belegt keine identischen Dateibytes. Vorhandene Versuchsidentitäten und laufende Aufträge erhalten. |
| `worker_invalid_job` | 3 | `inspect_request` | Auftragsidentität und Pflichtfelder gegen den Node-Vertrag prüfen; ungültigen Auftrag nicht ausführen. |
| `worker_invalid_response` | 3 | `inspect_response` | Antwort des Workers gegen das erwartete Schema prüfen; nicht validierte Ergebnisse zurückweisen. |
| `worker_invalid_settings` | 3 | `inspect_request` | Modell-, Provider- und Worker-Einstellungen gegen unterstützte Werte prüfen. |
| `worker_job_already_admitted` | 2 | `query_existing_attempt_without_resubmission` | Der Node hat den neuen Versuch vor dem Start abgelehnt, weil derselbe Auftrag bereits vorhanden ist. Den ursprünglichen Versuch anhand seiner Kennung abfragen. |
| `worker_loaded_diagnostics_unverified` | 2 | `verify_running_worker_diagnostics_without_interrupting_jobs` | Eine aktualisierte Datei allein belegt nicht, dass der ausführende Worker diese Fassung geladen hat. Prozessidentität, geladenen Startpfad und Diagnosefähigkeit des tatsächlich verwendeten Workers feststellen; unbekannte oder übermittelte Versuche nicht erneut senden und laufende Aufträge nicht unterbrechen. |
| `worker_node_mismatch` | 2 | `inspect_identity` | Adressierte und tatsächliche Geräteidentität vergleichen; Versuch nicht auf einem anderen Node fortsetzen. |
| `worker_response_too_large` | 3 | `inspect_response` | Worker-Antwortgröße und Grenzwert prüfen; abgeschnittene Daten nicht als gültiges Ergebnis behandeln. |
| `worker_spawn_error` | 2 | `inspect_worker` | Startpfad, Laufzeit, Rechte und verfügbare Ressourcen am konkreten Node prüfen. |
| `worker_unavailable` | 2 | `inspect_node_worker_availability` | Der Node hat den Versuch vor dem Start abgelehnt, weil der Worker nicht verfügbar ist. Dienst, Zugang und Workerdatei prüfen. |
| `worker_unclassified` | 3 | `inspect_worker` | Gespeicherte sichere Diagnose und konkreten Versuch prüfen; bei fehlender Evidenz Ursache offenlassen. |
| `workflow_canceled` | 3 | `group_workflow_cancellations_and_inspect_cause` | Repository, Workflow, Zeitpunkt und Abbruchursache prüfen; Abbrüche nach Workflow und Zeitfenster bündeln. |
| `workflow_cancelled` | 3 | `group_workflow_cancellations_and_inspect_cause` | Repository, Workflow, Zeitpunkt und Abbruchursache prüfen; Abbrüche nach Workflow und Zeitfenster bündeln. |
| `workflow_failure` | 2 | `inspect_workflow_and_logs` | Konkreten Workflow, fehlerhaften Job und verfügbare Logs prüfen; fehlende Logs nicht als Erfolg werten. |
| `workflow_gateway_result_wait_long` | 3 | `inspect_batch_by_target_language` | Empfang wartet mindestens 30 Minuten; Teilaufträge nach Zielsprache, Node, Status und Freigabe prüfen. Kein unbekannter Versuch wird erneut eingereicht. |
| `workflow_job_timeout_exceeded` | 2 | `inspect_job_budget_and_batch_progress` | Joblimit des aktuellen Projects-Workflows beträgt 300 Minuten; tatsächlichen Zustand der Teilaufträge, Freigaben und Ergebniszustellung prüfen. Keine erneute Übermittlung ungeklärter Versuche. |
| `workflow_queue_delay_exceeded` | 2 | `inspect_queue_delay_and_schedule` | Alter des Workflow-Laufs ab Erstellung und tatsächlichen Jobstart getrennt erfassen. Job-timeout begrenzt nicht die Warteschlange; festhängende Läufe benötigen einen externen Watchdog. |
| `workflow_queue_wait_long` | 3 | `inspect_queue_and_active_workflow` | Lauf wartet mindestens eine Stunde; konkurrierenden Lauf und verbleibendes Fünf-Stunden-Zeitbudget prüfen. |
| `workflow_run_age_exceeded` | 2 | `inspect_run_age_queue_and_cancel` | Gesamtalter des aktiven Workflow-Laufs ab Erstellung über fünf Stunden; Wartedauer und Joblaufzeit getrennt prüfen und GitHub-Stornierung überwachen. |
| `workflow_schedule_wrong_branch` | 3 | `inspect_default_branch_schedule` | GitHub Actions führt schedule-Ereignisse aus der Workflowdefinition auf dem Default-Branch aus. Default-Branch, dort vorhandene Workflowdatei, Zeitplan und letzten tatsächlich gestarteten Lauf prüfen; eine Definition nur in einem anderen Branch reicht nicht als Nachweis. |
| `workflow_source_preparation_slow` | 3 | `inspect_source_checkout_and_preparation` | Quellvorbereitung läuft mindestens 30 Minuten; Checkout, Quellindex und Dateien prüfen, ohne sie pauschal als fehlgeschlagen zu markieren. |

## Anbieterfehler: technische Erkennung und Behandlung

Die folgenden Regeln beschreiben die hinterlegte Erkennung; sie ersetzen nicht die Prüfung des konkreten Versuchs und seiner Anbieterantwort.

| Fehlerzustand | Erkennung | Behandlung |
| --- | --- | --- |
| `provider_usage_limit` | provider body indicates usage limit | `quota_or_plan_review` |
| `provider_billing` | HTTP 402 | `stop_current_model_review_billing` |
| `provider_multiple_failures` | different provider failure categories across model attempts | `inspect_distinct_provider_failures` |
| `provider_authentication` | HTTP 401 | `stop_current_model_review_credentials` |
| `provider_permission` | HTTP 403 | `review_permissions_and_provider_settings` |
| `provider_rate_limit` | HTTP 429 | `bounded_retry_with_backoff` |
| `provider_invalid_request` | HTTP 400 | `stop_current_model_review_request` |
| `provider_model_unavailable` | HTTP 404 | `stop_current_model_review_model` |
| `provider_server_error` | HTTP status at least 500 | `bounded_retry_with_backoff` |
| `provider_http_error` | other HTTP error | `inspect_status_without_secrets` |
| `provider_timeout` | provider request timeout | `bounded_retry_with_backoff` |
| `provider_transport` | provider URL or network error | `bounded_retry_with_backoff` |
| `provider_response_too_large` | response exceeds worker response size limit | `reject_and_inspect_limit` |
| `provider_invalid_json` | response is not valid JSON | `reject_and_inspect_provider_response` |
| `provider_missing_fields` | choice, message content or finish reason missing | `reject_and_inspect_provider_response` |
| `provider_incomplete_finish` | finish reason differs from stop | `reject_incomplete_output` |
| `provider_empty_content` | content is not a nonempty string | `reject_empty_output` |
| `provider_invalid_response` | response handling raises invalid structure or type | `reject_and_inspect_provider_response` |

## Sprachprüfungen und Grenzen

Die Prüftiefe unterscheidet sich je Zielsprache. Syntax, Kompilierung, Laufzeitverhalten und Darstellung sind getrennte Nachweise.

| Zielsprache | Prüfung | Prüfumfang | Zustand bei fehlendem Werkzeug |
| --- | --- | --- | --- |
| `javascript` | `node --check` | `syntax` | `validation_tool_unavailable` |
| `perl5` | `perl -c` | `syntax_with_compile_time_dependencies` | `validation_tool_unavailable` |
| `powershell` | `pwsh ScriptBlock.Create` | `syntax` | `validation_tool_unavailable` |
| `python` | `python compile` | `syntax` | `validation_tool_unavailable` |
| `shell` | `bash -n` | `syntax` | `validation_tool_unavailable` |
| `tcl` | `tclsh info complete` | `command_completeness_only` | `validation_tool_unavailable` |
| `perl6` | `raku -c` | `syntax_with_compile_time_dependencies` | `validation_tool_unavailable` |
| `ruby` | `ruby -c` | `syntax` | `validation_tool_unavailable` |
| `lua` | `luac -p` | `syntax` | `validation_tool_unavailable` |
| `go` | `gofmt -e` | `syntax_not_compile` | `validation_tool_unavailable` |
| `java` | `tree-sitter java` | `syntax_tree_not_compile` | `validation_tool_unavailable` |
| `c` | `tree-sitter c` | `syntax_tree_not_compile` | `validation_tool_unavailable` |
| `cpp` | `tree-sitter cpp` | `syntax_tree_not_compile` | `validation_tool_unavailable` |
| `php` | `tree-sitter php` | `syntax_tree_and_open_tag_not_runtime` | `validation_tool_unavailable` |
| `fsharp` | `tree-sitter fsharp` | `syntax_tree_not_compile` | `validation_tool_unavailable` |
| `css` | `tree-sitter css` | `syntax_tree_not_render` | `validation_tool_unavailable` |

## Reihenfolge der Anbieterfehler

Bei mehreren Diagnosen ist die im Code definierte Vorrangfolge: `provider_multiple_failures` → `provider_usage_limit` → `provider_billing` → `provider_authentication` → `provider_permission` → `provider_rate_limit` → `provider_invalid_request` → `provider_model_unavailable` → `provider_server_error` → `provider_timeout` → `provider_transport` → `provider_response_too_large` → `provider_invalid_json` → `provider_missing_fields` → `provider_incomplete_finish` → `provider_empty_content` → `provider_invalid_response` → `provider_http_error`.

## Ergänzungen im Betrieb

Neue belegte Zustände erhalten eine eindeutige Kennung, technische Erkennungsmerkmale, Priorität und ein nachvollziehbares Vorgehen. Fehlende Informationen werden ausdrücklich als ungeklärt geführt; keine Zugangsdaten oder unnötigen Rohantworten aufnehmen. Die Implementierung enthält weitere dynamisch beobachtete Zustände; die obigen Einträge allein beanspruchen nicht, alle möglichen Betriebsfehler abzudecken.

### Fehlende Module: sprachabhängige Triage

| Sprache | Zuordnung und mögliche Quelle |
| --- | --- |
| Perl 5 | Modulname aus `Can't locate … .pm in @INC` ableiten, verwendetes Perl, Dienstkonto, `@INC` und Projektabhängigkeiten prüfen. CPAN/MetaCPAN, vorhandenes `cpanfile`, `cpanm` oder ein passend zugeordnetes Systempaket berücksichtigen. |
| JavaScript | Modulname, Node-Version, `package.json` und Lockdatei prüfen; npm, pnpm oder yarn entsprechend dem Projekt verwenden. |
| Python | Importname und Paketname unterscheiden; Interpreter, virtuelle Umgebung und Abhängigkeitsdatei prüfen; pip entsprechend den Projektvorgaben verwenden. |
| Raku | Modul, Raku-Umgebung und `META6.json` prüfen; Quelle und `zef`-Zuordnung ermitteln. |
| PowerShell | Modul, PowerShell-Version, `PSModulePath` und freigegebenes Repository prüfen; vorhandene `Install-Module`-/`Update-Module`-Vorgaben berücksichtigen. |

Für **UUID::Tiny** ist [MetaCPAN](https://metacpan.org/pod/UUID%3A%3ATiny) die Modulreferenz; für **Sort::Key** die [entsprechende Modulreferenz](https://metacpan.org/pod/Sort%3A%3AKey). Nach Prüfung der zuständigen Umgebung ist `cpanm UUID::Tiny` beziehungsweise `cpanm Sort::Key` eine mögliche Bereitstellung. Keine Installation allein aufgrund einer Meldung. Im Triage-Ticket Modul, Sprache, Prüfumgebung, Erzeugniskennung, Diagnose und konkrete Optionen dokumentieren; danach die ursprüngliche Prüfung erneut durchführen.

### Diagnoseübergabe und Requests

Bei unterstützten Prüfungen legt der Manager Diagnose und Prüfsummen von Quelle und Erzeugnis unter `logs/abstractions-manager/validierungsdiagnosen/` ab. Der Observer liest den zugehörigen Datensatz, bewertet die Diagnose und kann bei verfügbarem Erzeugnis und bekannter Zeilennummer einen Dateiausschnitt für die Triage übernehmen. Die Modulhinweise unterscheiden die oben genannten Sprachumgebungen; sie installieren keine Abhängigkeiten automatisch.

Bei Requests erfasst der Worker Modellkennung, Anbieter, Fehlerklasse und HTTP-Status. Der Gateway-Transport validiert diese Felder; der Observer wertet die zugehörigen Logmeldungen aus. Der aktuelle Worker erfasst einen zulässigen strukturierten Anbieterfehlercode als `error_code`. HTTP 402 ohne eindeutigen Anbieterfehlercode wird als `provider_http_error` übergeben und im Observer als `payment_required_unclassified` bewertet. `HTTP_ERROR_ASSESSMENTS` unterscheidet etwa `insufficient_quota`, `insufficient_credits`, `invalid_api_key` und `model_not_found`. Der HTTP-Status allein belegt keinen bestimmten Kontostand.

## Anwendung in der Review-Koordination

`provider_catalog.py` ist die Quelle für Regel, Priorität und Maßnahmenkennung. Die Tabellenzeilen sind technische Handlungsreferenzen; historische Archivierungs- oder Einzelreporteraktionen aktivieren keine alte Verarbeitung. `linear_run_triage.py` mutiert keine Issues mehr.

Der aktuelle Observer übernimmt Sammeltriagen alle drei Stunden in eine sechsspaltige Tabelle nach Fehlertyp, Originalprioritäten, Anzahl, eindeutigen Quellbefunden, Wiederholungen und Zuletzt aufgetreten (Last Seen). Auch Syntax-Typzählung und einzelne Diagnosegruppen enthalten rechts den jeweils jüngsten belegten Zeitpunkt. `actions_node20_deprecated` behält die Aktion `review_action_runtime_upgrade`, `vercel_build_events_empty` die Aktion `inspect_deployment_state_and_log_availability`. Billing-Codes und Prioritäten werden mit ihrer konkreten Originalbezeichnung gezählt; keine Sammelbezeichnung ersetzt vorhandene Regeln. Einzelne Befunddetails aus Sammeltriagen werden dort nicht dargestellt.

`language_syntax_validation_failed` und `syntax_checker_missing_dependency` werden getrennt mit Diagnosegruppen und Wiederholungszählung übernommen; Quelltickets werden erst nach bestätigter Sicherung und Rücklesung archiviert. Ohne Archivfunktion bleiben sie erhalten. Sammeltriagen werden nach bestätigter Übernahme gelöscht. Die drei geschützten Sonderfälle und andere Einzelissues bleiben unverändert. [Abstraction Manager – Architektur und Betrieb](https://app.notion.com/p/4288d8ad3db981d5969aecc0f3ff9833) und [Observer-README](https://github.com/KikiKari/OpenClaw/blob/gateway1/work/abstractions-observer/README.md) beschreiben die Zustands- und Wiederaufnahmeregeln. Konkrete Befunde stehen ausschließlich in den entsprechenden Linear-Issues.
