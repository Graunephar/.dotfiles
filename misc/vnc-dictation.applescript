-- VNCDictation — make FreeFlow dictation land on the machine you're VNC'd INTO.
--
-- Problem: FreeFlow inserts by pasting (clipboard + a synthetic Cmd+V, then it
-- restores the clipboard). Screen Sharing forwards that Cmd+V as a bare "v", and
-- the clipboard is restored before it could sync anyway. FreeFlow is not patched
-- and the clipboard is not used.
--
-- Fix: FreeFlow logs every transcript, with the frontmost app, to its own SQLite
-- history. When a new one was dictated into Screen Sharing, erase the stray "v"
-- and type the text as real keystrokes, which Screen Sharing forwards.
--
-- Why an app and not a script: Accessibility (needed to send keystrokes) is
-- granted per app. Granting it to osascript would let ANY script type anywhere;
-- granting it to this applet lets only this code do it.
--
-- ponytail: typing goes through the LOCAL keyboard layout (Danish). A character
-- that layout can't type is dropped, and the remote Mac must use the same layout.
-- Long texts type at keystroke speed, not paste speed.
--
-- Build: misc/build-vnc-dictation.sh

property targetBundle : "com.apple.ScreenSharing"
property lastPK : 0

on sql(query)
	set db to POSIX path of (path to application support folder from user domain) & "FreeFlow/PipelineHistory.sqlite"
	return do shell script "/usr/bin/sqlite3 -readonly " & quoted form of db & " " & quoted form of query without altering line endings
end sql

on newestPK()
	set r to sql("select coalesce(max(Z_PK),0) from ZPIPELINEHISTORYENTRY")
	return (paragraph 1 of r) as integer
end newestPK

on run
	set lastPK to newestPK()
end run

on idle
	try
		set newest to newestPK()
		if newest > lastPK then
			set pks to paragraphs of sql("select Z_PK from ZPIPELINEHISTORYENTRY where Z_PK > " & lastPK & " and ZCONTEXTBUNDLEIDENTIFIER = '" & targetBundle & "' order by Z_PK")
			set lastPK to newest
			repeat with pk in pks
				if pk as text is not "" then
					set t to sql("select coalesce(nullif(ZPOSTPROCESSEDTRANSCRIPT,''), ZRAWTRANSCRIPT) from ZPIPELINEHISTORYENTRY where Z_PK = " & pk)
					-- sqlite3 ends its output with a newline; don't type it.
					if t ends with linefeed then set t to text 1 thru -2 of t
					if t is not "" then
						tell application "System Events"
							key code 51 -- Delete: removes the bare "v" FreeFlow's paste left behind
							keystroke t
						end tell
					end if
				end if
			end repeat
		end if
	on error errMsg
		do shell script "echo " & quoted form of ((current date) as text & " " & errMsg) & " >> /tmp/vnc-dictation.err"
	end try
	return 0.3
end idle
