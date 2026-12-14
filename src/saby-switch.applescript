use scripting additions

-- Saby Switch: one window with the current state and On/Off buttons, plus first-run install
-- and self-update from GitHub Releases. The payload (shell scripts, VERSION) lives in
-- Contents/Resources/payload/. No `property` declarations: a signed applet must not
-- write its state back into the bundle.

on cliPath()
	return "/usr/local/libexec/saby-switch/saby-switch"
end cliPath

on appPath()
	set p to POSIX path of (path to me)
	if p ends with "/" then set p to text 1 thru -2 of p
	return p
end appPath

on payloadPath()
	return appPath() & "/Contents/Resources/payload"
end payloadPath

on appVersion()
	try
		return do shell script "/bin/cat " & quoted form of (payloadPath() & "/VERSION")
	on error
		return "0"
	end try
end appVersion

on installedVersion()
	try
		return do shell script "/bin/cat /usr/local/libexec/saby-switch/VERSION"
	on error
		return ""
	end try
end installedVersion

-- Install or refresh root components from this app's payload (one administrator prompt).
on ensureInstalled()
	set mine to appVersion()
	set have to installedVersion()
	if have is mine then return true
	if have is "" then
		set msg to "Saby Switch нужно один раз установить: скрипты в /usr/local/libexec/saby-switch и правило sudo, чтобы включать и выключать Saby без пароля." & return & return & "macOS попросит пароль администратора."
		set btn to "Установить"
	else
		set msg to "Обновить компоненты Saby Switch с версии " & have & " до " & mine & "?" & return & return & "macOS попросит пароль администратора."
		set btn to "Обновить"
	end if
	set r to display dialog msg with title "Saby Switch " & mine buttons {"Отмена", btn} default button btn cancel button "Отмена" with icon note
	set userName to do shell script "/usr/bin/id -un"
	do shell script "/bin/bash " & quoted form of (payloadPath() & "/install-root.sh") & " " & quoted form of userName with administrator privileges
	return true
end ensureInstalled

-- Returns true if the app was updated and relaunched (caller must quit).
on checkForUpdate()
	try
		set res to do shell script "/bin/bash " & quoted form of (payloadPath() & "/update.sh") & " check " & quoted form of appVersion()
	on error
		return false
	end try
	set resLines to paragraphs of res
	if (count of resLines) is 0 then return false
	set firstLine to item 1 of resLines
	if firstLine does not start with "UPDATE " then return false
	set newVersion to text 8 thru -1 of firstLine
	set notes to ""
	if (count of resLines) > 1 then
		set AppleScript's text item delimiters to return
		set notes to (items 2 thru -1 of resLines) as text
		set AppleScript's text item delimiters to ""
	end if
	set msg to "Доступна новая версия " & newVersion & " (у вас " & appVersion() & ")." & return & return & "Что нового:" & return & notes
	set r to display dialog msg with title "Обновление Saby Switch" buttons {"Позже", "Обновить"} default button "Обновить" with icon note
	if button returned of r is not "Обновить" then return false
	try
		do shell script "/bin/bash " & quoted form of (payloadPath() & "/update.sh") & " apply " & quoted form of appPath() & " >/tmp/saby-switch-update.log 2>&1"
	on error errText
		display dialog "Не удалось обновить:" & return & errText & return & return & "Лог: /tmp/saby-switch-update.log" with title "Обновление Saby Switch" buttons {"OK"} default button "OK" with icon caution
		return false
	end try
	-- Relaunch the new version after this process exits.
	do shell script "(/bin/sleep 1; /usr/bin/open " & quoted form of appPath() & ") >/dev/null 2>&1 &"
	return true
end checkForUpdate

on readState()
	try
		set raw to do shell script quoted form of cliPath() & " state"
	on error errText
		return "Не удалось получить состояние:" & return & errText
	end try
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
end readState

on runAction(actionName)
	try
		do shell script quoted form of cliPath() & " " & actionName & " >/tmp/saby-switch.log 2>&1"
		return ""
	on error errText
		return "Ошибка: " & errText & return & "Лог: /tmp/saby-switch.log" & return & return
	end try
end runAction

on run
	if checkForUpdate() then return
	try
		ensureInstalled()
	on error number -128
		return
	end try
	set actionNote to ""
	repeat
		set msg to actionNote & readState()
		set dlgResult to display dialog msg with title "Saby Switch " & appVersion() buttons {"Закрыть", "Выключить", "Включить"} default button "Закрыть" cancel button "Закрыть" with icon note
		set picked to button returned of dlgResult
		if picked is "Включить" then
			set actionNote to runAction("on")
		else if picked is "Выключить" then
			set actionNote to runAction("off")
		end if
	end repeat
end run
