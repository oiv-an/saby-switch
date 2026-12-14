use scripting additions

-- Saby Switch: one window with the current state and On/Off buttons.
-- Calls the CLI installed by install.sh; root steps run without a password via sudoers.
property cli : "/usr/local/libexec/saby-switch/saby-switch"

on stripTag(raw)
	-- Drop the first line (machine tag ON/OFF/MIXED) and put a headline instead.
	set stateLines to paragraphs of raw
	if (count of stateLines) < 2 then return raw
	set tagLine to item 1 of stateLines
	if tagLine is "ON" then
		set head to "Saby ВКЛЮЧЁН"
	else if tagLine is "OFF" then
		set head to "Saby ВЫКЛЮЧЕН"
	else
		set head to "Saby включён частично"
	end if
	set AppleScript's text item delimiters to return
	set body to (items 2 thru -1 of stateLines) as text
	set AppleScript's text item delimiters to ""
	return head & return & return & body
end stripTag

on readState()
	try
		return stripTag(do shell script quoted form of cli & " state")
	on error errText
		return "Не удалось получить состояние (saby-switch установлен?)" & return & errText
	end try
end readState

on runAction(actionName)
	try
		do shell script quoted form of cli & " " & actionName & " >/tmp/saby-switch.log 2>&1"
		return ""
	on error errText
		return "Ошибка: " & errText & return & "Лог: /tmp/saby-switch.log" & return & return
	end try
end runAction

on run
	set actionNote to ""
	repeat
		set msg to actionNote & readState()
		set dlgResult to display dialog msg with title "Saby Switch" buttons {"Закрыть", "Выключить", "Включить"} default button "Закрыть" cancel button "Закрыть" with icon note
		set picked to button returned of dlgResult
		if picked is "Включить" then
			set actionNote to runAction("on")
		else if picked is "Выключить" then
			set actionNote to runAction("off")
		end if
	end repeat
end run
