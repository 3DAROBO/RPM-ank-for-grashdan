#Requires AutoHotkey v2
#SingleInstance Off
dest := A_ScriptDir . "\CivilRP.exe"
script := FileRead(A_ScriptDir . "\CivilRP.ahk", "RAW")
icon := FileRead(A_ScriptDir . "\CivilRP.ico", "RAW")
count := NumGet(icon, 4, "UShort")
if NumGet(icon, 0, "UInt") != 0x10000 || count < 1 || count > 64 || icon.Size < 6 + count * 16
    throw Error("Invalid CivilRP.ico")
FileCopy(A_ScriptDir . "\AutoHotkey64.exe", dest, 1)
handle := DllCall("BeginUpdateResourceW", "Str", dest, "Int", 0, "Ptr")
if !handle
    throw OSError()
try {
    PutResource(handle, 10, 1, script.Ptr, script.Size)
    ; Group entries use resource IDs in place of ICO file offsets.
    group := Buffer(6 + count * 14)
    DllCall("RtlMoveMemory", "Ptr", group, "Ptr", icon, "UPtr", 6)
    Loop count {
        entry := 6 + (A_Index - 1) * 16
        slot := 6 + (A_Index - 1) * 14
        size := NumGet(icon, entry + 8, "UInt")
        offset := NumGet(icon, entry + 12, "UInt")
        if !size || offset < 6 + count * 16 || offset + size > icon.Size
            throw Error("Invalid icon frame")
        id := 300 + A_Index
        PutResource(handle, 3, id, icon.Ptr + offset, size)
        DllCall("RtlMoveMemory", "Ptr", group.Ptr + slot, "Ptr", icon.Ptr + entry, "UPtr", 12)
        NumPut("UShort", id, group, slot + 12)
    }
    ; 159 is the primary icon group of AutoHotkey v2.0.26.
    PutResource(handle, 14, 159, group.Ptr, group.Size)
} catch Error as err {
    DllCall("EndUpdateResourceW", "Ptr", handle, "Int", 1)
    throw err
}
if !DllCall("EndUpdateResourceW", "Ptr", handle, "Int", 0, "Int")
    throw OSError()

PutResource(handle, typeId, id, address, length) {
    if !DllCall("UpdateResourceW", "Ptr", handle, "Ptr", typeId, "Ptr", id,
        "UShort", 0x409, "Ptr", address, "UInt", length, "Int")
        throw OSError()
}
