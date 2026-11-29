-- Mac Self Connect
--
-- Opens Screen Sharing onto ANOTHER user account on this same Mac,
-- while you stay logged in to your own.
--
-- macOS refuses to screen-share to its own address. So while this app is open,
-- it runs a tiny relay: 127.0.0.1:<port> (reachable from this Mac only) passes
-- each connection on to this Mac's own Screen Sharing (port 5900).
-- When you quit Screen Sharing, this app stops the relay and quits too.
-- Nothing is installed, and nothing runs while this app is closed.
--
-- Everything it does is in this file, plus relay.plist (the relay's settings)
-- in the app's Resources folder. You can read and change both.

property firstPort : 5901 -- the relay uses the first free port from here...
property lastPort : 5920 -- ...up to here
property relayLabel : "local.selfconnect.relay" -- must match the Label in relay.plist
property screenSharingID : "com.apple.ScreenSharing"

global relayPort, relayStarted, sawScreenSharing, startedAt

on run
	set relayStarted to false
	set sawScreenSharing to false
	set startedAt to current date
	stopRelay() -- clear a relay left over from an earlier run, if any

	-- 1. Screen Sharing has to be on (System Settings > General > Sharing).
	if not portOpen(5900) then
		set reply to button returned of (display dialog "Screen Sharing is turned off on this Mac." & return & return & ¬
			"Turn it on in System Settings > General > Sharing, then open Mac Self Connect again." buttons {"Quit", "Open Sharing Settings"} ¬
			default button 2 with title "Mac Self Connect" with icon caution)
		if reply is "Open Sharing Settings" then open location "x-apple.systempreferences:com.apple.Sharing-Settings.extension"
		quit
		return
	end if

	-- 2. Pick a port. If one already leads to Screen Sharing (for example a
	--    tunnel you set up yourself), use it. Otherwise start our own relay
	--    on the first free port.
	set relayPort to 0
	repeat with p from firstPort to lastPort
		if answersScreenSharing(p) then
			set relayPort to p
			exit repeat
		else if not portOpen(p) then
			try
				startRelay(p)
			on error errText
				display dialog "Couldn't start the relay on port " & p & "." & return & return & errText ¬
					buttons {"Quit"} default button 1 with title "Mac Self Connect" with icon stop
				quit
				return
			end try
			set relayPort to p
			set relayStarted to true
			exit repeat
		end if
	end repeat
	if relayPort is 0 then
		display dialog "No free port between " & firstPort & " and " & lastPort & "." ¬
			buttons {"Quit"} default button 1 with title "Mac Self Connect" with icon stop
		quit
		return
	end if

	-- 3. Open Screen Sharing on the relay. In the sign-in box, use the OTHER
	--    account's short name and password, then choose "Log in as yourself"
	--    (meaning the account you just typed).
	open location "vnc://127.0.0.1:" & relayPort

	-- Using someone else's relay: nothing for us to clean up, so we're done.
	if not relayStarted then quit
end run

-- While open, check every few seconds whether Screen Sharing has been closed.
on idle
	if application id screenSharingID is running then
		set sawScreenSharing to true
	else if sawScreenSharing or ((current date) - startedAt > 60) then
		quit
	end if
	return 3
end idle

-- Quitting this app (or closing Screen Sharing) stops the relay.
on quit
	if relayStarted then stopRelay()
	continue quit
end quit

-- Is anything listening on this port of this Mac?
on portOpen(p)
	try
		do shell script "/usr/bin/nc -z -G 2 127.0.0.1 " & p
		return true
	on error
		return false
	end try
end portOpen

-- Does this port answer the way Screen Sharing does (its greeting starts "RFB")?
on answersScreenSharing(p)
	try
		set greeting to do shell script "/usr/bin/nc -G 2 -w 2 127.0.0.1 " & p & " </dev/null 2>/dev/null | /usr/bin/head -c 3"
		return greeting is "RFB"
	on error
		return false
	end try
end answersScreenSharing

-- Load relay.plist into macOS's service manager (launchd) for this login only,
-- listening on the given port. It is not added to your login items.
on startRelay(p)
	set template to POSIX path of (path to resource "relay.plist")
	set relayFile to (POSIX path of (path to temporary items folder from user domain)) & "selfconnect-relay.plist"
	do shell script "/bin/cp " & quoted form of template & " " & quoted form of relayFile & ¬
		" && /usr/bin/plutil -replace Sockets.Listener.SockServiceName -string " & p & " " & quoted form of relayFile & ¬
		" && /bin/launchctl bootstrap gui/$(/usr/bin/id -u) " & quoted form of relayFile
end startRelay

on stopRelay()
	do shell script "/bin/launchctl bootout gui/$(/usr/bin/id -u)/" & relayLabel & " 2>/dev/null; true"
end stopRelay
