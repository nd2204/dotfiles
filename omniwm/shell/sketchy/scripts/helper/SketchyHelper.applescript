-- Sketchy helper: handles sketchy:// URLs opened by OmniWM widgets.
--   sketchy://mic/<url-encoded device uid>  -> set default audio input, then refresh vars
on open location theURL
	set helperPath to "/Users/nd2204/.config/omniwm/shell/sketchy/scripts/helper.sh"
	do shell script "/bin/sh " & quoted form of helperPath & " " & quoted form of theURL & " > /dev/null 2>&1 &"
end open location
