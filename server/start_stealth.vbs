Set WshShell = CreateObject("WScript.Shell")
WshShell.Run "cmd.exe /c start_server_usb.bat", 0, False
Set WshShell = Nothing
