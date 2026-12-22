-- (16.0.2) The "turn every feature on" setup used to switch on the speech features too, and a crowd's chat bubbles
-- were then read aloud without end. A profile that has every one of the speech features on that only that preset
-- would turn on together is set quiet once, with a chat line saying where to turn any of them back on.
-- A player who chose speech on purpose (a few of them) keeps it.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end

ns.SPEECH_PRESET_KEYS = { "speakAlerts", "readDialog", "readHover", "bubbleSpeak", "speakDirections", "keyNavSay", "screenReader" }

function ns:SpeechCalmOnce(db)
    if type(db) ~= "table" or db.speechCalm1602 then return 0 end
    db.speechCalm1602 = true
    for _, k in ipairs(ns.SPEECH_PRESET_KEYS) do
        if db[k] ~= true then return 0 end                -- (not all of them: chosen by hand, kept)
    end
    for _, k in ipairs(ns.SPEECH_PRESET_KEYS) do db[k] = false end
    if C_VoiceChat and type(C_VoiceChat.StopSpeakingText) == "function" then pcall(C_VoiceChat.StopSpeakingText) end
    self:Print("Reading aloud is off: it had been switched on with every other feature. Turn any of it back on under Accessibility, Hearing.")
    return #ns.SPEECH_PRESET_KEYS
end
