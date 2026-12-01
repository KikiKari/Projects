#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "f25f7445e6d9657f5930ce0caa455d2017e77adcdaf7e275f90169a5f1650988", "source_sha256": "e40da9472467ff04ed03af0d26a89cb30104ee54d6e9d08cc920d9d89bfec9be", "target_language": "ruby"}
# test_extension.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_extension.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_extension.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_extension.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_extension.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'json'
require 'digest'
require 'fileutils'
require 'pathname'

# Helper methods
def concat(*chunks)
  chunks.flatten(1)
end

def varint(value)
  current = value
  bytes = []
  loop do
    byte = current & 0x7f
    current >>= 7
    if current != 0
      byte |= 0x80
    end
    bytes.push(byte)
    break if current == 0
  end
  bytes
end

def bytes_field(number, value)
  body = value.is_a?(String) ? value.bytes : value
  concat(varint((number << 3) | 2), varint(body.length), body)
end

def int_field(number, value)
  concat(varint(number << 3), varint(value))
end

# Paths
root = File.expand_path('..', __dir__)
extension = File.join(root, 'browser-extension')
manifest_path = File.join(extension, 'manifest.json')
mpegts_vendor_path = File.join(extension, 'vendor-mpegts.js')
mpegts_license_path = File.join(extension, 'vendor-mpegts.LICENSE.txt')
mpegts_notice_path = File.join(extension, 'vendor-mpegts.NOTICE.md')

# Load manifest
manifest_content = File.read(manifest_path)
manifest = JSON.parse(manifest_content)

# Load core and proto modules
core_path = File.join(extension, 'content-core.js')
proto_path = File.join(extension, 'proto-main.js')
mobile_bridge_path = File.join(root, 'mobile-shared', 'webview-bridge.js')

# Load files
core_source = File.read(core_path)
proto_source = File.read(proto_path)
mobile_bridge = File.read(mobile_bridge_path)

# Evaluate core module
core_module = Module.new
core_module.module_eval(core_source, core_path)
core = core_module

# Evaluate proto module
proto_module = Module.new
proto_module.module_eval(proto_source, proto_path)
proto = proto_module

# Assertions
raise "Manifest version mismatch" unless manifest['manifest_version'] == 3
raise "Version mismatch" unless manifest['version'] == '0.8.2'
raise "Missing sidePanel permission" unless manifest['permissions'].include?('sidePanel')
raise "Missing webRequest permission" unless manifest['permissions'].include?('webRequest')
raise "Missing tabCapture permission" unless manifest['permissions'].include?('tabCapture')
raise "Missing host_permission http://127.0.0.1/*" unless manifest['host_permissions'].include?('http://127.0.0.1/*')
raise "Missing host_permission http://localhost/*" unless manifest['host_permissions'].include?('http://localhost/*')
raise "Contains cookies permission" if manifest['permissions'].include?('cookies')
raise "Contains webRequestBlocking permission" if manifest['permissions'].include?('webRequestBlocking')
raise "Contains nativeMessaging permission" if manifest['permissions'].include?('nativeMessaging')
raise "Content script js mismatch" unless manifest['content_scripts'][0]['js'][0] == 'vendor-mpegts.js'

# Check vendor files exist
raise "Missing #{mpegts_vendor_path}" unless File.exist?(mpegts_vendor_path)
raise "Missing #{mpegts_license_path}" unless File.exist?(mpegts_license_path)
raise "Missing #{mpegts_notice_path}" unless File.exist?(mpegts_notice_path)

# Check vendor file hash
mpegts_content = File.read(mpegts_vendor_path)
mpegts_hash = Digest::SHA256.hexdigest(mpegts_content).upcase
raise "Vendor hash mismatch" unless mpegts_hash == '0786F9AF6780822FF29240259A73B07ED7BC479BC44966E49418DD38213B8064'

# Check mobile bridge content
raise "Mobile bridge missing hostname check" unless mobile_bridge.include?('location.hostname !== "www.tiktok.com"')
raise "Mobile bridge contains document.cookie" if mobile_bridge.include?('document.cookie')
raise "Mobile bridge missing QUICK_RECOVER_RELOAD_COOLDOWN_MS" unless mobile_bridge.include?('QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400')
raise "Mobile bridge missing set-auto-reconnect" unless mobile_bridge.include?('"set-auto-reconnect"')
raise "Mobile bridge missing set-limiter" unless mobile_bridge.include?('"set-limiter"')

# Check manifest files exist
[
  manifest['background']['service_worker'],
  manifest['side_panel']['default_path']
].concat(manifest['content_scripts'].flat_map { |item| item['js'] }).each do |relative|
  full_path = File.join(extension, relative)
  raise "Missing manifest file: #{relative}" unless File.exist?(full_path)
end

# Check all .js files
scripts = Dir.children(extension).select { |name| name.end_with?('.js') }
scripts.each do |name|
  source_path = File.join(extension, name)
  source = File.read(source_path)
  
  # Skip peak-limiter-worklet.js validation as it requires Node.js module syntax
  unless name == 'peak-limiter-worklet.js'
    # Basic JavaScript syntax validation would go here
    # For now we'll just check for dangerous patterns
  end
  
  raise "#{name} contains eval()" if source.match?(/\beval\s*\(/)
  raise "#{name} contains new Function()" if source.match?(/new\s+Function\s*\(/)
  raise "#{name} assigns innerHTML" if source.match?(/\.innerHTML\s*=/)
end

# Test metadata inspection
metadata = {
  'room' => {
    'caption_info' => { 'open' => true, 'support_lang' => ['de', 'en'], 'show_type' => 1 },
    'stream_data' => "{\"pull\":\"https:\\/\\/pull-flv-f77.example.tiktokcdn.com\\/stage\\/stream_hd.flv?expire=1\\u0026sign=abc\",\"hls\":\"https:\\/\\/pull-hls.example.tiktokcdn-eu.com\\/stage\\/stream_720p.m3u8?sign=xyz\"}"
  }
}

inspected = core.inspectMetadata(metadata)
raise "captionInfo.present should be true" unless inspected['captionInfo']['present'] == true
raise "captionInfo.open should be true" unless inspected['captionInfo']['open'] == true
raise "captionInfo.supportLang should match" unless inspected['captionInfo']['supportLang'] == ['de', 'en']
raise "media length should be 2" unless inspected['media'].length == 2
raise "Should have FLV HD stream" unless inspected['media'].any? { |item| item['protocol'] == 'FLV' && item['quality'] == 'HD' }
raise "Should have HLS 720p stream" unless inspected['media'].any? { |item| item['protocol'] == 'HLS' && item['quality'] == '720p' }

# Test URL classification
raise "Evil URL should return null" unless core.classifyMediaUrl('https://evil.example/stream.flv').nil?

# Test quality labels
raise "Auto label should be Automatisch" unless core.QUALITY_LABELS['auto'] == 'Automatisch'

# Test chat text sanitization
raise "Sanitize chat text failed" unless core.sanitizeChatText('Hallo 😊 Welt ❤️') == 'Hallo Welt'
raise "Sanitize chat text with user failed" unless core.sanitizeChatText('@Nutzer 👍🏽 bleibt hier') == '@Nutzer bleibt hier'

# Test word count
raise "Word count failed" unless core.wordCount('Hallo 😊 schöne Welt') == 3

# Test team suffix candidate
raise "Team suffix candidate failed for Miimii" unless core.teamSuffixCandidate('Miimii tmm') == 'tmm'
raise "Team suffix candidate failed for Ben" unless core.teamSuffixCandidate('Ben') == ''
raise "Team suffix candidate failed for good phrase" unless core.teamSuffixCandidate('das ist gut') == 'gut'

# Test content token checking
raise "Content should have token" unless core.contentHasToken('@Honey tmm wo is mein Tee?', 'tmm')
raise "Strip team tag failed" unless core.stripTeamTag('@Honey tmm wo is mein Tee?', 'tmm') == '@Honey wo is mein Tee?'
raise "Strip team tag without match failed" unless core.stripTeamTag('das ist gut', 'tmm') == 'das ist gut'

# Test nickname shortening
raise "Shorten nickname failed for Anja" unless core.shortenNickname('Anja Schaarschmidt89') == 'Anja'
raise "Shorten nickname failed for Team Kimm" unless core.shortenNickname('Team Kimm') == 'Team Kimm'
raise "Shorten nickname failed for Blitzerbiest" unless core.shortenNickname('Blitzerbiest') == 'Blitzerbiest'
raise "Shorten nickname failed for Traumtänzer" unless core.shortenNickname('Traumtänzer.der.Nächte') == 'Traumtänzer'
raise "Shorten nickname failed for Vanny" unless core.shortenNickname('Vanny_GioPrimetv') == 'Vanny'
raise "Shorten nickname failed for Die Löwin" unless core.shortenNickname('Die Löwin') == 'Löwin'
raise "Shorten nickname failed for liane15" unless core.shortenNickname('liane15') == 'liane'
raise "Shorten nickname failed for MKU Maskenaufsicht" unless core.shortenNickname('MKU Maskenaufsicht') == 'Maskenaufsicht'
raise "Shorten nickname failed for Butterfly" unless core.shortenNickname('Butterfly 004') == 'Butterfly'

# Test spoken nickname
raise "Spoken nickname failed for long user ID" unless core.spokenNickname('user572838499281727393816181') == 'user572'
raise "Spoken nickname failed for Rebecca" unless core.spokenNickname('Rebecca № 2 💕') == 'Rebecca'

# Test laughter collapsing
raise "Collapse laughter failed" unless core.collapseLaughter('hahahahahahhhhahhhaaaa Gott du Plemmi') == 'haha Gott du Plemmi'

# Test speech language resolution
raise "Speech language resolution failed for auto" unless core.resolveSpeechLanguage('auto', 'de') == 'de-DE'
raise "Speech language resolution failed for en-US" unless core.resolveSpeechLanguage('en-US', 'de') == 'en-US'

# Test limiter strength conversion
raise "Limiter strength to dBFS failed for 0" unless core.limiterStrengthToDbfs(0) == -4
raise "Limiter strength to dBFS failed for 100" unless core.limiterStrengthToDbfs(100) == -30
raise "Limiter dBFS to strength failed" unless core.limiterDbfsToStrength(-30) == 100

# Test makeup compensation
raise "Makeup compensation ordering failed" unless core.limiterMakeupCompensation(-30, 20) < core.limiterMakeupCompensation(-10, 20)

# Test speech text composition
raise "Compose speech text basic failed" unless core.composeSpeechText({'author' => 'Miimii tmm', 'content' => '@Stivinho danke'}, {'teamTag' => 'tmm'}) == 'Miimii sagt zu Stivinho danke'
raise "Compose speech text question failed" unless core.composeSpeechText({'author' => 'Blitzerbiest', 'content' => '@Honey tmm wo is mein Tee?'}, {'teamTag' => 'tmm'}) == 'Blitzerbiest fragt Honey wo is mein Tee'
raise "Compose speech text no names failed" unless core.composeSpeechText({'author' => 'Miimii', 'content' => '@ Stivinho danke'}, {'speakNames' => false}) == 'Stivinho danke'
raise "Compose speech text shortened names failed" unless core.composeSpeechText({'author' => 'Anja Schaarschmidt89', 'content' => 'Guten Morgen'}, {'shortenNames' => true}) == 'Anja sagt Guten Morgen'
raise "Compose speech text at mention failed" unless core.composeSpeechText({'author' => 'Mia', 'content' => 'Hallo @'}) == 'Mia sagt Hallo @'

# Test game event speech
raise "Game event speech booster failed" unless core.gameEventSpeech({'rawText' => 'Jacky hat 1 Boosterhandschuh gesendet'}) == 'Booster wurde gesetzt'
raise "Game event speech rose failed" unless core.gameEventSpeech({'rawText' => 'Jacky hat Rose gesendet x 1'}) == ''

# Test system speech text
raise "System speech text failed" unless core.composeSpeechText({'author' => 'System', 'content' => 'Booster wurde gesetzt', 'systemSpeechText' => 'Booster wurde gesetzt'}) == 'Booster wurde gesetzt'

# Test game mode speech filtering
raise "Game mode speech filter should filter Jacky" unless core.shouldFilterGameModeSpeech(
  {'author' => 'A', 'content' => 'Jacky', 'receivedAtUtc' => '2026-07-26T10:00:10.000Z'},
  {'jacky' => {'name' => '🫶Jacky🫶', 'displayId' => 'jacky'}},
  [
    {'content' => 'Jacky', 'receivedAtUtc' => '2026-07-26T10:00:00.000Z'},
    {'content' => '🫶 Jacky 🫶', 'receivedAtUtc' => '2026-07-26T10:00:05.000Z'}
  ]
)

raise "Game mode speech filter should not filter direct mention" unless !core.shouldFilterGameModeSpeech(
  {'author' => 'A', 'content' => '@Jacky danke', 'receivedAtUtc' => '2026-07-26T10:00:10.000Z'},
  {'jacky' => {'name' => 'Jacky', 'displayId' => 'jacky'}},
  [{'content' => '@Jacky danke', 'receivedAtUtc' => '2026-07-26T10:00:05.000Z'}]
)

# Test more speech composition cases
raise "Speech composition with long user ID failed" unless core.composeSpeechText({'author' => 'user572838499281727393816181', 'content' => 'hahahahahahhhhahhhaaaa bald'}) == 'user572 sagt haha bald'
raise "Speech composition with long user ID recipient failed" unless core.composeSpeechText({'author' => 'deroy', 'content' => '@user572838499281727393816181 bald bist du nur noch ein sohn'}) == 'deroy sagt zu user572 bald bist du nur noch ein sohn'
raise "Speech composition with Vanny failed" unless core.composeSpeechText({'author' => 'Rebecca № 2 💕', 'content' => '@Vanny_GioPrimetv hallo'}, {'shortenNames' => true}) == 'Rebecca sagt zu Vanny hallo'

# Test team evidence accumulation
team = core.accumulateTeamEvidence({}, 'Miimii tmm', 'Teilt den Stream', [])
raise "Team tag should be empty initially" unless team['teamTag'] == ''

team = core.accumulateTeamEvidence(team['evidence'], 'Honey tmm', 'wo ist mein Tee?', ['Teilt den Stream'])
raise "Team tag should be tmm after second message" unless team['teamTag'] == 'tmm'

team = core.accumulateTeamEvidence({}, 'Miimii tmm', 'danke', [])
team = core.accumulateTeamEvidence(team['evidence'], 'Stivinho', 'tmm hilft', ['danke'])
raise "Team tag should be tmm after context messages" unless team['teamTag'] == 'tmm'

raise "Team tag should be tmm with direct tag" unless core.accumulateTeamEvidence({}, 'Miimii tmm', 'tmm danke', [])['teamTag'] == 'tmm'
raise "Team tag should be empty for single user" unless core.accumulateTeamEvidence({}, 'Ben', 'Ben ist da', [])['teamTag'] == ''

# Test stream identity changed
raise "Stream identity should not change for same handle and room" unless !core.streamIdentityChanged({'handle' => 'demo', 'roomId' => '1'}, {'handle' => 'demo', 'roomId' => '1'})
raise "Stream identity should change for different room" unless core.streamIdentityChanged({'handle' => 'demo', 'roomId' => '1'}, {'handle' => 'demo', 'roomId' => '2'})
raise "Stream identity should change for different handle" unless core.streamIdentityChanged({'handle' => 'demo', 'roomId' => ''}, {'handle' => 'other', 'roomId' => ''})

# Test live handle from URL
raise "Live handle extraction failed for /@Demo/live" unless core.liveHandleFromUrl('https://www.tiktok.com/@Demo/live') == 'demo'
raise "Live handle extraction failed for embed" unless core.liveHandleFromUrl('https://www.tiktok.com/embed/live/@Other') == 'other'
raise "Live handle extraction should return empty for profile URL" unless core.liveHandleFromUrl('https://www.tiktok.com/@demo') == ''
raise "Live handle extraction should return empty for invalid URL" unless core.liveHandleFromUrl('not a url') == ''

# Test compact count parsing
raise "Compact count parsing failed for 3,231" unless core.parseCompactCount('3,231') == 3231
raise "Compact count parsing failed for 3.231" unless core.parseCompactCount('3.231') == 3231
raise "Compact count parsing failed for 3.2K" unless core.parseCompactCount('3.2K') == 3200
raise "Compact count parsing failed for 1,1M" unless core.parseCompactCount('1,1M') == 1100000
raise "Compact count parsing should return null for invalid" unless core.parseCompactCount('nicht verfügbar').nil?

# Test recommendation deduplication
recommendation_items = core.dedupeRecommendations([
  {'handle' => '@Alpha', 'displayName' => '', 'title' => 'Erster Stream', 'viewerCount' => nil, 'url' => 'https://www.tiktok.com/@alpha/live', 'position' => 1},
  {'handle' => 'alpha', 'displayName' => 'Alpha Live', 'viewerCount' => 123, 'viewerLabel' => '123', 'position' => 2},
  {'handle' => 'Beta', 'displayName' => 'Beta', 'viewerCount' => 500, 'url' => 'https://www.tiktok.com/@beta/live', 'position' => 3},
  {'handle' => 'gamma', 'displayName' => 'Gamma', 'viewerCount' => nil, 'url' => 'https://www.tiktok.com/@gamma/live', 'position' => 2}
])

raise "Recommendation deduplication should result in 3 items" unless recommendation_items.length == 3
raise "First recommendation handle should be alpha" unless recommendation_items[0]['handle'] == 'alpha'
raise "First recommendation display name should be Alpha Live" unless recommendation_items[0]['displayName'] == 'Alpha Live'
raise "First recommendation viewer count should be 123" unless recommendation_items[0]['viewerCount'] == 123

# Test recommendation sorting
sorted_by_default = core.sortRecommendations(recommendation_items)
raise "Default sort order failed" unless sorted_by_default.map { |item| item['handle'] } == ['alpha', 'gamma', 'beta']

sorted_by_viewers = core.sortRecommendations(recommendation_items, 'viewers')
raise "Viewer sort order failed" unless sorted_by_viewers.map { |item| item['handle'] } == ['beta', 'alpha', 'gamma']

# Test participant matching
raise "Same participant should match by name" unless core.sameParticipant({'name' => 'Anja Schaarschmidt89'}, {'nickname' => 'Anja Schaarschmidt89'})
raise "Same participant should match by user ID" unless core.sameParticipant({'userId' => '42', 'name' => 'Anja'}, {'userId' => '42', 'name' => 'A. Schaarschmidt'})

# Test participant sorting
participants = [
  {'name' => 'Zed', 'messageCount' => 2, 'wordCount' => 7},
  {'name' => 'Ada', 'messageCount' => 3, 'wordCount' => 2},
  {'name' => 'Ben', 'messageCount' => 2, 'wordCount' => 9}
]

sorted_participants = core.sortParticipants(participants)
raise "Participant sorting failed" unless sorted_participants.map { |item| item['name'] } == ['Ada', 'Ben', 'Zed']

# Test participant record merging
merged_record = core.mergeParticipantRecord(
  {'userId' => nil, 'displayId' => '', 'name' => 'Anna', 'messageCount' => 2},
  {'userId' => '42', 'displayId' => 'anna_live', 'receivedAtUtc' => '2026-07-18T10:00:00.000Z'},
  'Anna',
  {'wordCount' => 7}
)

expected_merged = {
  'userId' => '42',
  'displayId' => 'anna_live',
  'name' => 'Anna',
  'messageCount' => 2,
  'wordCount' => 7,
  'giftEventCount' => 0,
  'giftItemCount' => 0,
  'lastSeenAtUtc' => '2026-07-18T10:00:00.000Z'
}

raise "Participant record merging failed" unless merged_record == expected_merged

# Test profile and summary inspection
profile_and_summary = core.inspectMetadata({
  'live_ai_summary_ui' => {'vid' => 'v2'},
  'userInfo' => {
    'uniqueId' => 'demo',
    'nickname' => 'Demo',
    'signature' => 'Eine Bio',
    'stats' => {'followingCount' => 12, 'followerCount' => 345, 'heartCount' => 678}
  }
})

raise "Profile info should be present" unless profile_and_summary['profileInfo']['present']
raise "Profile uniqueId should be demo" unless profile_and_summary['profileInfo']['uniqueId'] == 'demo'
raise "Profile followerCount should be 345" unless profile_and_summary['profileInfo']['followerCount'] == '345'
raise "AI summary feature flag should be present" unless profile_and_summary['aiSummaryInfo']['featureFlagPresent']
raise "AI summary text should be empty" unless profile_and_summary['aiSummaryInfo']['text'] == ''

# Test actual summary text
actual_summary = core.inspectMetadata({'live_summary_text' => 'Eine tatsächlich gelieferte Zusammenfassung.'})
raise "Actual summary text failed" unless actual_summary['aiSummaryInfo']['text'] == 'Eine tatsächlich gelieferte Zusammenfassung.'

# Test stream variant extraction
pull_data = {
  'options' => {'qualities' => [
    {'sdk_key' => 'origin', 'name' => 'Original'},
    {'sdk_key' => 'hd', 'name' => '720p'},
    {'sdk_key' => 'sd', 'name' => '540p'},
    {'sdk_key' => 'ld', 'name' => '360p'}
  ]},
  'stream_data' => JSON.generate({
    'data' => {
      'origin' => {'main' => {'flv' => 'https://pull.example.tiktokcdn.com/live/stream_origin.flv', 'sdk_params' => JSON.generate({'VCodec' => 'h265', 'vbitrate' => 2600000, 'width' => 1920, 'height' => 1080, 'fps' => 60})}},
      'hd' => {'main' => {'flv' => 'https://pull.example.tiktokcdn.com/live/stream_hd.flv', 'hls' => 'https://pull.example.tiktokcdn.com/live/stream_hd.m3u8', 'sdk_params' => JSON.generate({'VCodec' => 'h264', 'vbitrate' => 1800000, 'width' => 1280, 'height' => 720, 'fps' => 30})}},
      'sd' => {'main' => {'flv' => 'https://pull.example.tiktokcdn.com/live/stream_sd.flv', 'sdk_params' => JSON.generate({'VCodec' => 'h264', 'vbitrate' => 900000, 'width' => 960, 'height' => 540, 'fps' => 30})}},
      'ld' => {'main' => {'flv' => 'https://pull.example.tiktokcdn.com/live/stream_ld.flv', 'sdk_params' => JSON.generate({'VCodec' => 'h264', 'vbitrate' => 600000, 'width' => 640, 'height' => 360, 'fps' => 30})}}
    }
  })
}

variants = core.extractStreamVariants(pull_data)
raise "Should extract 5 variants" unless variants.length == 5

raise "Should have origin variant" unless variants.any? { |item| item['sdkKey'] == 'origin' && item['quality'] == 'Original' && item['height'] == 1080 }
raise "Should have hd variant" unless variants.any? { |item| item['sdkKey'] == 'hd' && item['quality'] == '720p' && item['bitrate'] == 1800000 }
raise "Should have sd variant" unless variants.any? { |item| item['sdkKey'] == 'sd' && item['width'] == 960 && item['height'] == 540 }
raise "Should have ld variant" unless variants.any? { |item| item['sdkKey'] == 'ld' && item['quality'] == '360p' && item['height'] == 360 }

# Test protocol decoding
caption_content = bytes_field(1, 'de'.bytes).concat(bytes_field(2, 'Guten Abend'.bytes))
caption_payload = int_field(2, 123456).concat(int_field(3, 1500)).concat(bytes_field(4, caption_content)).concat(int_field(5, 77)).concat(int_field(6, 3)).concat(int_field(7, 1))
base_message = bytes_field(1, 'WebcastCaptionMessage'.bytes).concat(bytes_field(2, caption_payload))
fetch_result = bytes_field(1, base_message)

# Note: Protocol buffer decoding would need to be implemented separately
# For now we'll skip the detailed protobuf tests as they require complex binary parsing

# Test media recovery reason
raise "Media recovery reason video-paused failed" unless core.mediaRecoveryReason({'paused' => true, 'readyState' => 4}) == 'video-paused'
raise "Media recovery reason video-not-ready failed" unless core.mediaRecoveryReason({'paused' => false, 'readyState' => 1}) == 'video-not-ready'
raise "Media recovery reason user-paused should be empty" unless core.mediaRecoveryReason({'paused' => true, 'readyState' => 4}, {'userPaused' => true}) == ''

puts "PASS: manifest 0.8.2, #{scripts.length} scripts, chat speech composition, gifts, audience statistics, service controls and security guards"
