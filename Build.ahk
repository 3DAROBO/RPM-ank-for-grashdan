#Requires AutoHotkey v2
#SingleInstance Off
dest := A_ScriptDir . "\CivilRP.exe"
src := A_ScriptDir . "\CivilRP.ahk"
FileCopy(A_ScriptDir . "\AutoHotkey64.exe", dest, 1)
script := FileRead(src, "RAW")
handle := DllCall("BeginUpdateResourceW", "Str", dest, "Int", 0, "Ptr")
if !handle
    throw OSError()
if !DllCall("UpdateResourceW", "Ptr", handle, "Ptr", 10, "Ptr", 1,
    "UShort", 0x409, "Ptr", script, "UInt", script.Size, "Int") {
    errorCode := A_LastError
    DllCall("EndUpdateResourceW", "Ptr", handle, "Int", 1)
    throw OSError(errorCode)
}
if !DllCall("EndUpdateResourceW", "Ptr", handle, "Int", 0, "Int")
    throw OSError()
