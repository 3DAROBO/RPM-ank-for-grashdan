#Requires AutoHotkey v2.0
#SingleInstance Ignore

Persistent()
SetKeyDelay(25, 30)
SetWinDelay(50)

appVersion := "4.6.0"
if A_IsCompiled && A_Args.Length && A_Args[1] = "--civilrp-apply"
    ApplyStagedUpdate()
iconPath := A_IsCompiled ? A_ScriptFullPath : A_ScriptDir . "\CivilRP.ico"
if FileExist(iconPath)
    TraySetIcon(iconPath, 1, true)
updateBoot := ReadUpdateBoot()
releaseRepo := "3DAROBO/RPM-ank-for-grashdan"
updateTrayLabel := "Проверить обновления"
updateRequest := 0
updateDeadline := 0
updateInteractive := false
updateReleaseUrl := ""
updateMode := ""
availableUpdate := 0
stagedUpdate := ""
autoUpdateLabel := "Устанавливать обновления автоматически"
section := "scenes"
palette := 0
buttonStyles := Map()
dataDir := A_AppData "\CivilRP"
dataFile := dataDir "\scenes.tsv"
prefsFile := dataDir "\preferences.tsv"
intervals := [800, 1500, 2500]  ; milliseconds
modifiers := Map("^", "Ctrl", "!", "Alt", "+", "Shift", "#", "Win")
captureOpen := false
draftKey := ""

folders := [{Name: "Без папки", Key: ""}]
currentFolder := 1
visibleScenes := []
quick := 0
scenes := []
registered := []
manualWindow := 0
manualResult := ""
manualMark := "[в чат] "
settingsOpen := false
selected := 0
gameWindow := 0
playing := false
stopRequested := false

try {
    prefs := LoadPreferences()
    scenes := LoadScenes()
    ValidateBindings(prefs, scenes)
} catch Error as err {
    MsgBox("Не удалось прочитать данные программы.`n" . dataFile . "`n`n" . err.Message,
        "Отыгровки гражданина", "Iconx")
    ExitApp()
}

app := Gui("+Resize +MinSize840x490", "CivilRP  |  Minecraft Java  ·  v" . appVersion)
app.SetFont("s10", "Segoe UI")
anchors := []
edges := []
sidebar := app.AddText("x0 y0 w176 h490")
Anchor(sidebar, 0, 0, 0, 1)
app.SetFont("s14 w650", "Segoe UI")
if FileExist(iconPath)
    app.AddPicture("x10 y14 w24 h24 Icon1", iconPath)
brand := app.AddText("x39 y12 w76 h30", "CivilRP")
app.SetFont("s9 norm", "Segoe UI")
sideVersion := app.AddText("x116 y19 w52 h21 Right", "v" . appVersion)
app.SetFont("s10 norm", "Segoe UI")
scenesNav := AddStyledButton("x8 y52 w160 h36", "Отыгровки", "scenes", "home")
settingsBtn := AddStyledButton("x8 y93 w160 h36", "Бинды", "", "keys")
optionsNav := AddStyledButton("x8 y134 w160 h36", "Параметры", "options", "settings")
delayLink := AddStyledButton("x8 y175 w160 h36", "Интервал  " . SecondsText(prefs.Delay) . " с", "", "clock")
delayLink.OnEvent("Click", FocusDelay)
app.SetFont("s9 norm", "Segoe UI")
shortcutHint := app.AddText("x15 y228 w152 h93", "")
updateStatus := app.AddText("x14 y326 w150 h72", "")
app.SetFont("s10 norm", "Segoe UI")
quickTheme := AddStyledButton("x8 y405 w50 h34", "Сменить тему", "", "sun")
quickUpdate := AddStyledButton("x63 y405 w50 h34", "Проверить обновления", "", "refresh")
quickMinimize := AddStyledButton("x118 y405 w50 h34", "Свернуть на панель задач", "", "hide")
quickTheme.OnEvent("Click", ToggleTheme)
quickUpdate.OnEvent("Click", UpdateAction)
quickMinimize.OnEvent("Click", MinimizeEditor)
aboutNav := AddStyledButton("x8 y444 w160 h36", "Информация", "about", "info")
for item in [quickTheme, quickUpdate, quickMinimize, aboutNav, updateStatus]
    Anchor(item, 0, 1)
Frame(184, 8, 648, 472, 0, 0, 1, 1)
app.SetFont("s11 w600", "Segoe UI")
sectionTitle := app.AddText("x194 y17 w628 h24 Center", "Отыгровки")
Anchor(sectionTitle, 0, 0, 1)
editorLines := []
Frame(194, 48, 216, 394, 0, 0, 0, 1, editorLines)
Frame(418, 48, 404, 394, 0, 0, 1, 1, editorLines)
app.SetFont("s10 w600", "Segoe UI")
libraryTitle := app.AddText("x204 y57 w196 h21 +0x8000", "Папка")
nameLabel := app.AddText("x430 y57 w320 h21", "Название отыгровки")
app.SetFont("s10 norm", "Segoe UI")
folderBtn := AddStyledButton("x204 y82 w196 h29", "")
folderBtn.OnEvent("Click", FolderMenu)
createFolder := AddStyledButton("x204 y116 w95 h28", "+ Папка")
editFolder := AddStyledButton("x305 y116 w95 h28", "Настроить")
createFolder.OnEvent("Click", FolderDialog.Bind(true))
editFolder.OnEvent("Click", FolderDialog.Bind(false))
removeFolderBtn := AddStyledButton("x204 y149 w196 h28", "Удалить папку", "danger", "trash")
removeFolderBtn.OnEvent("Click", DeleteCurrentFolder)
sceneList := app.AddListBox("x204 y186 w196 h178 -E0x200 +0x100")
newBtn := AddStyledButton("x204 y371 w95 h28", "+ Добавить")
deleteBtn := AddStyledButton("x305 y371 w95 h28", "Удалить")
moveBtn := AddStyledButton("x204 y404 w196 h28", "Перенести в папку…")
moveBtn.OnEvent("Click", MoveMenu)
Anchor(sceneList, 0, 0, 0, 1)
for item in [newBtn, deleteBtn, moveBtn]
    Anchor(item, 0, 1)
nameEdit := app.AddEdit("x430 y82 w380 h29 -E0x200")
bodyLabel := app.AddText("x430 y121 w360 h22", "Текст для игрового чата")
DllCall("LoadLibraryW", "Str", "Msftedit.dll", "Ptr")
bodyEdit := app.AddCustom("ClassRICHEDIT50W x430 y145 w380 h174 +0x00A11044")
SendMessage(0x445, 0, 1, bodyEdit.Hwnd)
app.SetFont("s9 norm", "Segoe UI")
lineHint := app.AddText("x430 y326 w380 h22", "Метка [в чат] оставляет строку для ручной отправки.")
app.SetFont("s10 norm", "Segoe UI")
markBtn := AddStyledButton("x430 y351 w148 h31", "В чат / Авто")
sceneKey := AddStyledButton("x586 y351 w224 h31", "Бинд: без клавиши")
saveBtn := AddStyledButton("x430 y398 w148 h34", "Сохранить", "", "save")
playBtn := AddStyledButton("x586 y398 w224 h34", "Воспроизвести", "primary", "play")
app.SetFont("s9 norm", "Segoe UI")
status := app.AddText("x196 y451 w624 h24 +0x8000", "")
Anchor(nameEdit, 0, 0, 1)
Anchor(bodyEdit, 0, 0, 1, 1)
for item in [lineHint, status]
    Anchor(item, 0, 1, 1)
for item in [markBtn, saveBtn]
    Anchor(item, 0, 1)
for item in [sceneKey, playBtn]
    Anchor(item, 0, 1, 1)

optionLines := []
Frame(194, 48, 310, 274, 0.5, 0.5, 0, 0, optionLines)
Frame(512, 48, 310, 274, 0.5, 0.5, 0, 0, optionLines)
Frame(194, 330, 628, 140, 0.5, 0.5, 0, 0, optionLines)
app.SetFont("s10 w600", "Segoe UI")
playOptionsLabel := app.AddText("x208 y63 w282 h24", "Интервал отправки")
pauseTitle := app.AddText("x526 y63 w282 h24", "Перед отыгровкой")
themeLabel := app.AddText("x526 y167 w282 h24", "Оформление")
updatesLabel := app.AddText("x210 y346 w340 h24", "Обновления CivilRP")
app.SetFont("s9 norm", "Segoe UI")
intervalLabel := app.AddText("x208 y91 w282 h26", "Пауза между строками отыгровки")
app.SetFont("s10 norm", "Segoe UI")
intervalButtons := []
for index, ms in intervals {
    option := AddStyledButton("x" . (208 + (index - 1) * 96) . " y123 w90 h31", SecondsText(ms) . " с", "delay-" . ms)
    option.OnEvent("Click", SaveInterval.Bind(ms))
    intervalButtons.Push(option)
}
delayInput := app.AddEdit("x208 y169 w108 h29 Center -E0x200", SecondsText(prefs.Delay))
secondsLabel := app.AddText("x327 y174 w160 h23", "секунд")
app.SetFont("s9 norm", "Segoe UI")
delayNote := app.AddText("x208 y211 w282 h47", "От 0 до 3600 секунд. Например, 1,25 или 3.")
delayInput.OnEvent("Change", DelayEdited)
app.SetFont("s10 norm", "Segoe UI")
applyDelay := AddStyledButton("x208 y272 w282 h35", "Применить", "primary", "save")
applyDelay.OnEvent("Click", ApplyDelayInput)
autoPauseBox := app.AddCheckbox("x526 y91 w282 h26 Checked" . prefs.AutoPause, "Распознавать меню Esc")
app.SetFont("s9 norm", "Segoe UI")
pauseNote := app.AddText("x526 y120 w282 h38", PauseHint())
app.SetFont("s10 norm", "Segoe UI")
themeBtn := AddStyledButton("x526 y196 w282 h32", "", "", "sun")
settingsKeys := AddStyledButton("x526 y236 w282 h32", "Настроить бинды", "", "keys")
settingsKeys.OnEvent("Click", ShowSettings)
backBtn := AddStyledButton("x526 y275 w282 h32", "К отыгровкам", "", "home")
backBtn.OnEvent("Click", (*) => ShowSection("scenes"))
autoUpdates := app.AddCheckbox("x210 y378 w358 h26 Checked" . (A_IsCompiled && prefs.AutoUpdate), "Устанавливать обновления автоматически")
autoUpdates.Enabled := A_IsCompiled
app.SetFont("s9 norm", "Segoe UI")
versionNote := app.AddText("x210 y418 w350 h30", "Установлена версия " . appVersion)
app.SetFont("s10 norm", "Segoe UI")
updateBtn := AddStyledButton("x574 y359 w232 h36", "Проверить обновления", "", "refresh")
releaseBtn := AddStyledButton("x574 y403 w232 h36", "Открыть GitHub")
releaseBtn.OnEvent("Click", (*) => Run("https://github.com/" . releaseRepo))
optionItems := [delayInput, secondsLabel, applyDelay, delayNote, pauseTitle, pauseNote, themeLabel,
    themeBtn, settingsKeys, backBtn, playOptionsLabel, intervalLabel, autoPauseBox, updatesLabel,
    autoUpdates, versionNote, updateBtn, releaseBtn, intervalButtons*]
for item in optionItems
    Anchor(item, 0.5, 0.5)
for item in optionLines
    optionItems.Push(item)

app.SetFont("s17 w650", "Segoe UI")
aboutHeading := app.AddText("x210 y145 w596 h40 Center", "CivilRP v" . appVersion)
app.SetFont("s10 norm", "Segoe UI")
aboutText := app.AddText("x210 y206 w596 h62 Center",
    "Редактор отыгровок для Minecraft Java Edition.`nМинус — на панель задач, крестик — в трей.")
aboutLink := AddStyledButton("x403 y282 w210 h36", "Открыть GitHub")
for item in [aboutHeading, aboutText, aboutLink]
    Anchor(item, 0.5, 0.5)
sectionControls := Map(
    "scenes", [folderBtn, createFolder, editFolder, removeFolderBtn, moveBtn, libraryTitle,
        nameLabel, bodyLabel, sceneList, nameEdit, bodyEdit, lineHint, markBtn, sceneKey,
        newBtn, deleteBtn, saveBtn, playBtn, status, editorLines*],
    "options", optionItems,
    "about", [aboutHeading, aboutText, aboutLink])
mainLabels := [pauseTitle, secondsLabel, sectionTitle, libraryTitle, nameLabel, bodyLabel, themeLabel, playOptionsLabel,
    updatesLabel, aboutHeading, aboutText]
mutedLabels := [intervalLabel, delayNote, pauseNote, lineHint, status, versionNote]
scenesNav.OnEvent("Click", (*) => ShowSection("scenes"))
optionsNav.OnEvent("Click", (*) => ShowSection("options"))
aboutNav.OnEvent("Click", (*) => ShowSection("about"))
themeBtn.OnEvent("Click", ToggleTheme)
aboutLink.OnEvent("Click", (*) => Run("https://github.com/" . releaseRepo))
OnMessage(0x002B, DrawStyledButton)

sceneList.OnEvent("Change", OnSelect)
nameEdit.OnEvent("Change", (*) => UpdateButtons())
markBtn.OnEvent("Click", ToggleManualLine)
sceneKey.OnEvent("Click", (*) => CaptureKey(app, SetSceneKey, true))
autoPauseBox.OnEvent("Click", SavePlaybackPreference.Bind("AutoPause"))
settingsBtn.OnEvent("Click", ShowSettings)
updateBtn.OnEvent("Click", UpdateAction)
autoUpdates.OnEvent("Click", ToggleAutoUpdate)
OnMessage(0x111, OnEditorCommand)
newBtn.OnEvent("Click", NewScene)
deleteBtn.OnEvent("Click", DeleteScene)
saveBtn.OnEvent("Click", SaveScene)
playBtn.OnEvent("Click", (*) => PlayScene(bodyEdit.Text))
app.OnEvent("Close", HideToTray)
app.OnEvent("Size", OnWindowSize)
A_IconTip := "Отыгровки гражданина"
A_TrayMenu.Delete()
A_TrayMenu.Add("Открыть меню", ShowMenu)
A_TrayMenu.Add("Выход", ExitFromTray)
A_TrayMenu.Insert("2&", updateTrayLabel, UpdateAction)
if A_IsCompiled {
    A_TrayMenu.Insert("3&", autoUpdateLabel, ToggleAutoUpdate)
    RefreshAutoUpdateOption()
}
A_TrayMenu.Default := "Открыть меню"

ApplyTheme()
ShowSection("scenes")
RegisterBindings()
app.Show("w840 h490" . (updateBoot.Hidden ? " Hide" : (updateBoot.Minimized ? " NA" : "")))
if updateBoot.Minimized
    MinimizeEditor()
RedrawTheme()
ShowFolder(scenes.Length ? scenes[1].Folder : 1)
SetIdleStatus()
OnExit(RemoveUnusedUpdate)
if A_IsCompiled
    SetTimer(RefreshShellIcon, -600)
if updateBoot.Helper {
    if !updateBoot.SkipCheck
        try FileAppend("ready", UpdateReadyPath(A_ScriptFullPath, updateBoot.Helper))
    SetTimer(CleanUpdateStage, 500)
}
if updateBoot.SkipCheck
    updateStatus.Text := "Обновление не установлено. Можно скачать его вручную."
else {
    SetTimer(CheckForUpdate, -1200)
    SetTimer(() => CheckForUpdate(), 6 * 60 * 60 * 1000)
}
return

#HotIf section = "options" && WinActive("ahk_id " . app.Hwnd) && DllCall("GetFocus", "Ptr") = delayInput.Hwnd
Enter::ApplyDelayInput()
NumpadEnter::ApplyDelayInput()

#HotIf manualWindow && WinActive("ahk_id " . manualWindow)
~*$Enter Up::FinishManual("sent")
~*$NumpadEnter Up::FinishManual("sent")
~*$Esc Up::FinishManual("cancelled")
#HotIf

RefreshShellIcon() {
    ; Notify Explorer only for this copy and its desktop shortcut. Do not edit
    ; shortcuts or reset the system icon cache.
    NotifyItem(A_ScriptFullPath)
    link := A_Desktop . "\CivilRP.lnk"
    if FileExist(link) {
        try {
            FileGetShortcut(link, &target)
            if target = A_ScriptFullPath
                NotifyItem(link)
        }
    }

    NotifyItem(path) {
        ; SHCNE_UPDATEITEM, SHCNF_PATHW | SHCNF_FLUSHNOWAIT
        try DllCall("Shell32\SHChangeNotify", "Int", 0x2000, "UInt", 0x2005,
            "WStr", path, "Ptr", 0)
    }
}

UpdateAction(*) {
    if updateReleaseUrl != "" {
        try {
            Run(updateReleaseUrl)
        } catch Error {
            updateStatus.Text := "Не удалось открыть страницу релиза."
        }
        return
    }
    ShowMenu()
    CheckForUpdate(true)
}

ToggleAutoUpdate(*) {
    global prefs
    updated := prefs.Clone()
    updated.AutoUpdate := !prefs.AutoUpdate
    try {
        CommitPreferences(updated)
        prefs := updated
    } catch Error {
        updateStatus.Text := "Не удалось сохранить настройку."
    }
    RefreshAutoUpdateOption()
    if prefs.AutoUpdate && availableUpdate && !stagedUpdate
        DownloadUpdate()
}

RefreshAutoUpdateOption() {
    autoUpdates.Value := prefs.AutoUpdate
    if prefs.AutoUpdate
        A_TrayMenu.Check(autoUpdateLabel)
    else
        A_TrayMenu.Uncheck(autoUpdateLabel)
}

CheckForUpdate(interactive := false) {
    global updateInteractive
    if !updateRequest || updateMode = "check"
        updateInteractive := updateInteractive || interactive
    if updateRequest
        return
    if interactive
        updateStatus.Text := "Проверяю GitHub…"
    StartUpdateRequest("https://api.github.com/repos/" . releaseRepo . "/releases/latest", "check")
}

StartUpdateRequest(url, mode) {
    global updateRequest, updateDeadline, updateMode
    updateMode := mode
    request := 0
    try {
        request := ComObject("Msxml2.XMLHTTP.6.0")
        updateRequest := request
        request.Open("GET", url, true)
        request.SetRequestHeader("User-Agent", "CivilRP/" . appVersion)
        if mode = "check"
            request.SetRequestHeader("Accept", "application/vnd.github+json")
        request.Send()
        updateDeadline := A_TickCount + 30000
        SetTimer(PollUpdateRequest, 125)
    } catch Error {
        FinishUpdateRequest(request, true)
    }
}

PollUpdateRequest() {
    request := updateRequest
    try {
        if request.ReadyState != 4 {
            if A_TickCount < updateDeadline
                return
            request.Abort()
            FinishUpdateRequest(request, true)
            return
        }
    } catch Error {
        FinishUpdateRequest(request, true)
        return
    }
    FinishUpdateRequest(request, false)
}

FinishUpdateRequest(request, failed) {
    global updateRequest, updateInteractive, updateMode
    SetTimer(PollUpdateRequest, 0)
    mode := updateMode
    interactive := updateInteractive
    updateMode := ""
    updateRequest := 0
    updateInteractive := false

    try {
        if failed
            throw Error("Нет ответа от GitHub.")
        if request.Status != 200
            throw Error("GitHub вернул HTTP " . request.Status . ".")
        if mode = "download"
            StageUpdate(request.ResponseBody)
        else
            AcceptRelease(request.ResponseText, interactive)
    } catch Error as err {
        if interactive || mode = "download"
            updateStatus.Text := mode = "download"
                ? "Обновление не установлено. Можно скачать его вручную."
                : "Проверка не удалась. " . err.Message
    }
}

AcceptRelease(response, interactive) {
    global updateReleaseUrl, updateTrayLabel, availableUpdate
    release := ReadReleaseTag(response)
    if !IsVersionNewer(release.Version, appVersion) {
        versionNote.Text := "У вас последняя версия  ·  v" . appVersion
        if interactive
            updateStatus.Text := versionNote.Text
        return
    }

    updateReleaseUrl := "https://github.com/" . releaseRepo . "/releases/tag/" . release.Tag
    label := "Обновление " . release.Tag
    if updateTrayLabel != label {
        A_TrayMenu.Rename(updateTrayLabel, label)
        updateTrayLabel := label
        updateBtn.Text := label
    }
    updateStatus.Text := "Доступна версия " . release.Tag . "."
    versionNote.Text := updateStatus.Text
    if RegExMatch(response, "CivilRP-Update: ([0-9a-f]{40}) ([0-9a-f]{64})(?![0-9a-f])", &manifest) {
        availableUpdate := {Commit: manifest[1], Hash: manifest[2], Tag: release.Tag}
        if A_IsCompiled && prefs.AutoUpdate {
            DownloadUpdate()
            return
        }
    }
    if !interactive
        TrayTip("Доступна версия " . release.Tag . ". Страница загрузки находится в меню значка.", "CivilRP")
}

DownloadUpdate() {
    if !A_IsCompiled || !prefs.AutoUpdate || !availableUpdate || updateRequest || stagedUpdate
        return
    updateStatus.Text := "Загружаю CivilRP " . availableUpdate.Tag . "…"
    StartUpdateRequest("https://raw.githubusercontent.com/" . releaseRepo . "/" . availableUpdate.Commit . "/CivilRP.exe",
        "download")
}

StageUpdate(body) {
    global stagedUpdate
    if !prefs.AutoUpdate
        return
    file := A_ScriptFullPath . ".update-" . ProcessExist() . ".exe"
    try {
        SaveVerifiedUpdate(body, availableUpdate.Hash, file)
    } catch Error {
        try FileDelete(file)
        throw
    }
    stagedUpdate := file
    updateStatus.Text := "Обновление готово. Жду завершения работы в редакторе."
    SetTimer(InstallWhenIdle, 1000)
}

SaveVerifiedUpdate(body, expected, path) {
    if ComObjType(body) != 0x2011
        throw Error("GitHub не вернул файл обновления.")
    array := ComObjValue(body)
    if DllCall("OleAut32\SafeArrayGetLBound", "Ptr", array, "UInt", 1, "Int*", &lower := 0, "Int")
        || DllCall("OleAut32\SafeArrayGetUBound", "Ptr", array, "UInt", 1, "Int*", &upper := 0, "Int")
        throw Error("Не удалось прочитать файл обновления.")
    length := upper - lower + 1
    if length < 65536 || length > 16 * 1024 * 1024
        throw Error("Недопустимый размер обновления.")
    if DllCall("OleAut32\SafeArrayAccessData", "Ptr", array, "Ptr*", &bytes := 0, "Int")
        throw Error("Не удалось прочитать файл обновления.")
    try {
        if NumGet(bytes, "UShort") != 0x5A4D || Sha256(bytes, length) != expected
            throw Error("Файл обновления не прошёл проверку SHA-256.")
        handle := FileOpen(path, "w")
        try {
            if handle.RawWrite(bytes, length) != length
                throw Error("Не удалось записать файл обновления.")
        } finally {
            handle.Close()
        }
    } finally {
        DllCall("OleAut32\SafeArrayUnaccessData", "Ptr", array, "Int")
    }
}

Sha256(bytes, length) {
    digest := Buffer(32)
    digestLength := digest.Size
    if !DllCall("Crypt32\CryptHashCertificate2", "WStr", "SHA256", "UInt", 0, "Ptr", 0,
        "Ptr", bytes, "UInt", length, "Ptr", digest, "UInt*", &digestLength, "Int") || digestLength != 32
        throw OSError()
    hex := ""
    Loop digestLength
        hex .= Format("{:02x}", NumGet(digest, A_Index - 1, "UChar"))
    return hex
}

InstallWhenIdle() {
    global stagedUpdate
    Critical("On")
    if !prefs.AutoUpdate {
        SetTimer(InstallWhenIdle, 0)
        try FileDelete(stagedUpdate)
        stagedUpdate := ""
        updateStatus.Text := "Автоматическая установка отключена."
        return
    }
    if quick || playing || settingsOpen || captureOpen || ParseDelay(delayInput.Value) != prefs.Delay || HasDraft() || WinExist("ahk_class #32770 ahk_pid " . ProcessExist())
        return

    SetTimer(InstallWhenIdle, 0)
    try {
        mode := !DllCall("IsWindowVisible", "Ptr", app.Hwnd) ? "hide"
            : (WinActive(app.Hwnd) && !DllCall("IsIconic", "Ptr", app.Hwnd) ? "show" : "min")
        Run(QuotedPath(stagedUpdate) . " --civilrp-apply " . ProcessExist() . " " . mode)
        stagedUpdate := ""
        ExitApp()
    } catch Error {
        try FileDelete(stagedUpdate)
        stagedUpdate := ""
        updateStatus.Text := "Обновление не установлено. Можно скачать его вручную."
    }
}

RemoveUnusedUpdate(*) {
    if stagedUpdate
        try FileDelete(stagedUpdate)
}

QuotedPath(path) {
    return '"' . path . '"'
}

ReadUpdateBoot() {
    boot := {Helper: 0, Parent: 0, Hidden: false, Minimized: false, SkipCheck: false}
    if A_Args.Length = 4 && (A_Args[1] = "--civilrp-finish" || A_Args[1] = "--civilrp-skip-update")
        && A_Args[2] ~= "^[1-9][0-9]{0,9}$" && A_Args[3] ~= "^[1-9][0-9]{0,9}$" {
        boot.Helper := Integer(A_Args[2])
        boot.Parent := Integer(A_Args[3])
        boot.Hidden := A_Args[4] = "hide"
        boot.Minimized := A_Args[4] = "min"
        boot.SkipCheck := A_Args[1] = "--civilrp-skip-update"
    }
    return boot
}

UpdateReadyPath(target, helperPid) {
    return target . ".ready-" . helperPid
}

CleanUpdateStage() {
    if ProcessExist(updateBoot.Helper)
        return
    SetTimer(CleanUpdateStage, 0)
    try FileDelete(A_ScriptFullPath . ".update-" . updateBoot.Parent . ".exe")
}

ApplyStagedUpdate() {
    if A_Args.Length != 3 || !(A_Args[2] ~= "^[1-9][0-9]{0,9}$")
        || !(A_Args[3] = "show" || A_Args[3] = "hide" || A_Args[3] = "min")
        || !RegExMatch(A_ScriptFullPath, "i)^(.*\.exe)\.update-([1-9][0-9]{0,9})\.exe$", &name)
        || name[2] != A_Args[2]
        ExitApp(1)

    target := name[1]
    parentPid := Integer(A_Args[2])
    if ProcessWaitClose(parentPid, 15)
        ExitApp(1)
    helperPid := ProcessExist()
    backup := target . ".backup-" . helperPid
    replacement := target . ".swap-" . helperPid
    readyFile := UpdateReadyPath(target, helperPid)
    launchedPid := 0
    replaced := false
    try {
        FileCopy(target, backup)
        FileCopy(A_ScriptFullPath, replacement)
        ReplaceUpdateFile(replacement, target)
        replaced := true
        Run(QuotedPath(target) . " --civilrp-finish " . helperPid . " " . parentPid . " " . A_Args[3], , , &launchedPid)
        deadline := A_TickCount + 12000
        while !FileExist(readyFile) {
            if !ProcessExist(launchedPid) || A_TickCount >= deadline
                throw Error("Новая версия не запустилась.")
            Sleep(100)
        }
        try FileDelete(backup)
        try FileDelete(readyFile)
    } catch Error {
        try {
            if replaced {
                if launchedPid && ProcessExist(launchedPid) {
                    ProcessClose(launchedPid)
                    ProcessWaitClose(launchedPid, 5)
                }
                ReplaceUpdateFile(backup, target)
            }
            if !replaced && FileExist(backup)
                try FileDelete(backup)
            Run(QuotedPath(target) . " --civilrp-skip-update " . helperPid . " " . parentPid . " " . A_Args[3])
        } catch Error as err {
            MsgBox("Обновление прервано. Резервная копия находится рядом с CivilRP.exe.`n" . err.Message,
                "CivilRP", "Icon!")
        }
    } finally {
        if FileExist(replacement)
            try FileDelete(replacement)
    }
    ExitApp()
}

ReplaceUpdateFile(source, target) {
    if !DllCall("MoveFileExW", "Str", source, "Str", target, "UInt", 0x9, "Int")
        throw OSError()
}

ReadReleaseTag(response) {
    if !RegExMatch(response, '"tag_name"\s*:\s*"(v?((?:0|[1-9][0-9]{0,8})\.(?:0|[1-9][0-9]{0,8})\.(?:0|[1-9][0-9]{0,8})))"', &match)
        throw Error("В ответе GitHub нет номера стабильной версии.")
    return {Tag: match[1], Version: match[2]}
}

IsVersionNewer(latest, current) {
    installed := StrSplit(current, ".")
    for index, part in StrSplit(latest, ".") {
        difference := Integer(part) - Integer(installed[index])
        if difference
            return difference > 0
    }
    return false
}

GameHotkeys(*) {
    return !quick && !playing && !settingsOpen && !captureOpen && IsGame(WinExist("A"))
}

StopHotkey(*) {
    return playing
}

KeyLabel(key) {
    if key = ""
        return "Без клавиши"
    if !RegExMatch(key, "^([\^!+#]*)(.+)$", &parts)
        return key
    label := ""
    for symbol in StrSplit(parts[1])
        label .= modifiers[symbol] . "+"
    name := GetKeyName(parts[2])
    return label . (name != "" ? name : parts[2])
}

CaptureKey(owner, applyKey, canClear := false, *) {
    global captureOpen
    if captureOpen
        return
    captureOpen := true
    dialog := Gui("+Owner" . owner.Hwnd . " -MinimizeBox -MaximizeBox", "Назначить клавишу")
    dialog.SetFont("s10", "Segoe UI")
    dialog.AddText("w365 h46", "Нажми клавишу или сочетание: до трёх Ctrl, Alt, Shift, Win плюс основная клавиша.")
    hint := dialog.AddText("xm w365 h28", "Ожидание нажатия…")
    dialog.AddButton("xm y+6 w100", "Отмена").OnEvent("Click", (*) => CancelCapture())
    if canClear
        dialog.AddButton("x+8 yp w125", "Убрать бинд").OnEvent("Click", (*) => ClearCapture())
    dialog.OnEvent("Close", (*) => CancelCapture())
    hook := InputHook("L0 T15")
    hook.KeyOpt("{All}", "NS")
    state := {Dialog: dialog, Hint: hint, Held: Map(), Key: "", Apply: false}
    hook.OnKeyDown := CaptureDown.Bind(state)
    hook.OnKeyUp := CaptureUp.Bind(state)
    focusTimer := CheckCaptureFocus.Bind(state, hook)
    hook.OnEnd := CaptureEnded.Bind(owner, state, applyKey, focusTimer)
    ApplyDialogTheme(dialog)
    owner.Opt("+Disabled")
    dialog.Show()
    hook.Start()
    SetTimer(focusTimer, 75)

    CancelCapture() {
        state.Apply := false
        hook.Stop()
    }

    ClearCapture() {
        state.Key := ""
        state.Apply := true
        hook.Stop()
    }
}

CaptureDown(state, hook, vk, sc) {
    if !WinActive("ahk_id " . state.Dialog.Hwnd) {
        state.Apply := false
        hook.Stop()
        return
    }
    if state.Held.Has(vk)
        return
    symbol := KeyModifier(vk)
    state.Held[vk] := symbol
    if symbol != "" || state.Apply
        return

    prefix := ""
    for modifier in ["^", "!", "+", "#"] {
        for vk, held in state.Held {
            if held = modifier {
                prefix .= modifier
                break
            }
        }
    }
    if state.Held.Count > 4 || StrLen(prefix) > 3 || (!sc && !(vk >= 0x30 && vk <= 0x39) && !(vk >= 0x41 && vk <= 0x5A)) {
        state.Hint.Text := "Используй сочетание из двух, трёх или четырёх клавиш."
        return
    }
    if (vk >= 0x30 && vk <= 0x39) || (vk >= 0x41 && vk <= 0x5A)
        name := Chr(vk)
    else if vk >= 0x70 && vk <= 0x87
        name := "F" . (vk - 0x6F)
    else
        name := Format("sc{:03X}", sc)
    state.Key := prefix . name
    state.Apply := true
    state.Hint.Text := KeyLabel(state.Key) . " — отпусти клавиши"
}

CaptureUp(state, hook, vk, sc) {
    if state.Held.Has(vk)
        state.Held.Delete(vk)
    if state.Apply && !state.Held.Count
        hook.Stop()
}

CheckCaptureFocus(state, hook) {
    if !WinActive("ahk_id " . state.Dialog.Hwnd) {
        state.Apply := false
        hook.Stop()
    }
}

CaptureEnded(owner, state, applyKey, focusTimer, hook) {
    global captureOpen
    SetTimer(focusTimer, 0)
    owner.Opt("-Disabled")
    state.Dialog.Destroy()
    captureOpen := false
    if state.Apply && hook.EndReason = "Stopped"
        applyKey.Call(state.Key)
}

KeyModifier(vk) {
    static modifierKeys := Map(0x10, "+", 0xA0, "+", 0xA1, "+", 0x11, "^", 0xA2, "^", 0xA3, "^",
        0x12, "!", 0xA4, "!", 0xA5, "!", 0x5B, "#", 0x5C, "#")
    return modifierKeys.Has(vk) ? modifierKeys[vk] : ""
}

SetSceneKey(key) {
    global draftKey
    draftKey := key
    sceneKey.Text := "Бинд: " . (key = "" ? "без клавиши" : KeyLabel(key))
    UpdateButtons()
}

SetKeyChoice(choices, field, button, key) {
    choices[field] := key
    button.Text := KeyLabel(key)
}

ValidateBindings(settings, library, groups := unset) {
    if !IsSet(groups)
        groups := folders
    used := Map()
    used.CaseSense := "Off"
    for binding in [[settings.Menu, "Открыть меню"], [settings.Play, "Воспроизвести выбранное"],
        [settings.Stop, "Остановить"]] {
        ValidateKey(binding[1], binding[2], used, binding[2] = "Остановить")
    }
    for folder in groups {
        if folder.Key != ""
            ValidateKey(folder.Key, "Папка " . folder.Name, used)
    }
    for scene in library {
        if scene.Key != ""
            ValidateKey(scene.Key, scene.Name, used)
    }
}

ValidateKey(key, title, used, isStop := false) {
    if !RegExMatch(key, "i)^(\^?!?\+?#?)([A-Z0-9]|F(?:[1-9]|1[0-9]|2[0-4])|sc[0-9A-F]{3})$", &parts)
        || StrLen(parts[1]) > 3 || parts[2] = "sc000"
        throw Error("Выберите допустимую клавишу для «" . title . "».")
    if isStop && (parts[2] = "sc001" || parts[2] = "sc01C" || parts[2] = "sc11C")
        throw Error("Для остановки выберите клавишу, отличную от Esc и Enter.")
    if used.Has(key)
        throw Error(KeyLabel(key) . " уже назначена на «" . used[key] . "». Выберите другую клавишу.")
    used[key] := title
}

RegisterBindings() {
    global registered
    HotIf(GameHotkeys)
    for key in registered
        Hotkey(key, "Off")
    Hotkey(prefs.Menu, ShowMenu, "On")
    Hotkey(prefs.Play, PlaySelected, "On")
    registered := [prefs.Menu, prefs.Play]
    for index, scene in scenes {
        if scene.Key != "" {
            Hotkey(scene.Key, PlaySaved.Bind(index), "On")
            registered.Push(scene.Key)
        }
    }

    for i, folder in folders {
        if folder.Key != "" {
            Hotkey(folder.Key, OpenQuick.Bind(i), "On")
            registered.Push(folder.Key)
        }
    }
    HotIf(StopHotkey)
    static previousStop := ""
    if previousStop != ""
        Hotkey(previousStop, "Off")
    Hotkey(prefs.Stop, RequestStop, "On")
    previousStop := prefs.Stop
    HotIf()
    shortcutHint.Text := KeyLabel(prefs.Menu) . "   Меню`n`n" . KeyLabel(prefs.Play)
        . "   Запуск`n`n" . KeyLabel(prefs.Stop) . "   Стоп"
}

ShowSettings(*) {
    global settingsOpen
    if settingsOpen || playing
        return
    settingsOpen := true
    dialog := Gui("+Owner" . app.Hwnd . " -MinimizeBox -MaximizeBox", "Горячие клавиши")
    dialog.SetFont("s10", "Segoe UI")
    choices := Map()
    for row in [["Menu", "Открыть меню"], ["Play", "Воспроизвести выбранное"], ["Stop", "Остановить"]] {
        field := row[1]
        dialog.AddText("xm w220 h27", row[2])
        choices[field] := prefs.%field%
        button := dialog.AddButton("x+12 yp w190 h27", KeyLabel(choices[field]))
        button.OnEvent("Click", CaptureKey.Bind(dialog, SetKeyChoice.Bind(choices, field, button), false))
    }
    dialog.AddButton("xm y+15 w120 Default", "Сохранить").OnEvent("Click", SaveSettings.Bind(dialog, choices))
    dialog.AddButton("x+8 yp w100", "Отмена").OnEvent("Click", (*) => CloseSettings(dialog))
    dialog.OnEvent("Close", (*) => CloseSettings(dialog))
    dialog.OnEvent("Escape", (*) => CloseSettings(dialog))
    ApplyDialogTheme(dialog)
    app.Opt("+Disabled")
    dialog.Show()
}

SaveSettings(dialog, choices, *) {
    global prefs
    updated := prefs.Clone()
    for field, key in choices
        updated.%field% := key
    try {
        ValidateBindings(updated, scenes)
        CommitPreferences(updated)
    } catch Error as err {
        MsgBox(err.Message, "Горячие клавиши", "Icon! Owner" . dialog.Hwnd)
        return
    }
    prefs := updated
    RegisterBindings()
    CloseSettings(dialog)
}

CloseSettings(dialog) {
    global settingsOpen
    app.Opt("-Disabled")
    dialog.Destroy()
    settingsOpen := false
}

PauseHint() {
    return prefs.AutoPause ? "Esc нажимается только при обнаружении меню паузы."
        : "Проверка отключена. Перед запуском вернитесь в игру вручную."
}

SavePlaybackPreference(field, control, *) {
    global prefs
    updated := prefs.Clone()
    updated.%field% := control.Value
    try {
        CommitPreferences(updated)
        prefs := updated
        pauseNote.Text := PauseHint()
        SetIdleStatus()
    } catch Error as err {
        control.Value := prefs.%field%
        pauseNote.Text := "Не удалось сохранить настройку. " . err.Message
    }
}

SecondsText(ms) {
    return RTrim(RTrim(Format("{},{:03}", ms // 1000, Mod(ms, 1000)), "0"), ",")
}

ParseDelay(value) {
    value := Trim(value)
    if !RegExMatch(value, "^([0-9]{1,4})(?:[.,]([0-9]{1,3}))?$", &parts)
        return -1
    ms := Integer(parts[1]) * 1000 + Integer(SubStr(parts[2] . "000", 1, 3))
    return ms <= 3600000 ? ms : -1
}

DelayEdited(*) {
    ms := ParseDelay(delayInput.Value)
    delayNote.Text := ms < 0 ? "Введите от 0 до 3600 секунд, до трёх знаков после запятой."
        : (ms = prefs.Delay ? "Текущий интервал  ·  " . SecondsText(ms) . " с"
        : "Нажмите «Применить». Сейчас действует интервал " . SecondsText(prefs.Delay) . " с.")
}

ApplyDelayInput(*) {
    ms := ParseDelay(delayInput.Value)
    if ms < 0 {
        DelayEdited()
        delayInput.Focus()
        return
    }
    SaveInterval(ms)
}

SaveInterval(ms, *) {
    global prefs
    updated := prefs.Clone()
    updated.Delay := ms
    try CommitPreferences(updated)
    catch Error {
        delayNote.Text := "Не удалось записать настройки. Проверьте доступ к папке CivilRP."
        return
    }
    prefs := updated
    delayInput.Value := SecondsText(ms)
    delayLink.Text := "Интервал  " . SecondsText(ms) . " с"
    delayNote.Text := "Сохранено  ·  " . SecondsText(ms) . " с между строками"
    RedrawTheme()
}

PlaySelected(*) {
    if selected
        PlaySaved(selected)
    else
        ShowMenu()
}

PlaySaved(index, *) {
    scene := scenes[index]
    PlayScene(scene.Body)
}

ShowMenu(*) {
    CloseQuick()
    global gameWindow
    if playing || settingsOpen || captureOpen
        return
    active := WinExist("A")
    if IsGame(active)
        gameWindow := active
    app.Show("Restore")
    RedrawTheme()
}

MinimizeEditor(*) {
    ; A game hotkey should never bring a tray-hidden editor back to the taskbar.
    if DllCall("IsWindowVisible", "Ptr", app.Hwnd) && !DllCall("IsIconic", "Ptr", app.Hwnd)
        DllCall("ShowWindow", "Ptr", app.Hwnd, "Int", 7)  ; SW_SHOWMINNOACTIVE
}

HideToTray(*) {
    app.Hide()
    return true
}

; Store the original bounds to prevent rounding drift after repeated resizes.
Anchor(control, dx, dy, dw := 0, dh := 0) {
    control.GetPos(&x, &y, &w, &h)
    anchors.Push({Ctrl: control, X: x, Y: y, W: w, H: h, DX: dx, DY: dy, DW: dw, DH: dh})
}

Frame(x, y, w, h, dx, dy, dw, dh, group := 0) {
    Edge(x, y, w, 1, dx, dy, dw, 0)
    Edge(x, y + h - 1, w, 1, dx, dy + dh, dw, 0)
    Edge(x, y, 1, h, dx, dy, 0, dh)
    Edge(x + w - 1, y, 1, h, dx + dw, dy, 0, dh)
    Edge(left, top, width, height, ax, ay, aw, ah) {
        line := app.AddText("x" left " y" top " w" width " h" height)
        edges.Push(line)
        if group
            group.Push(line)
        Anchor(line, ax, ay, aw, ah)
    }
}

FocusDelay(*) {
    ShowSection("options")
    delayInput.Focus()
    SendMessage(0xB1, 0, -1, delayInput.Hwnd)
}

OnWindowSize(window, minMax, width, height) {
    if minMax = -1
        return
    dx := width - 840
    dy := height - 490
    for a in anchors
        a.Ctrl.Move(a.X + Round(dx * a.DX), a.Y + Round(dy * a.DY),
            a.W + Round(dx * a.DW), a.H + Round(dy * a.DH))
    RedrawTheme()
}

AddStyledButton(options, caption, role := "", icon := "") {
    control := app.AddButton(options, caption)
    buttonStyles[control.Hwnd] := {Control: control, Role: role, Icon: icon}
    return control
}

ShowSection(nextSection) {
    global section
    section := nextSection
    titles := Map("scenes", "Отыгровки", "options", "Параметры", "about", "О программе")
    sectionTitle.Text := titles[section]
    for key, controls in sectionControls {
        for control in controls
            control.Visible := key = section
    }
    RedrawTheme()
}

ToggleTheme(*) {
    global prefs
    updated := prefs.Clone()
    updated.Theme := prefs.Theme = "dark" ? "light" : "dark"
    try {
        CommitPreferences(updated)
        prefs := updated
        ApplyTheme()
    } catch Error {
        updateStatus.Text := "Не удалось сохранить тему."
    }
}

ApplyTheme() {
    global palette
    dark := prefs.Theme = "dark"
    palette := dark
        ? {Root: "181818", Sidebar: "151515", Input: "232323", Text: "F5F5F5", Muted: "B5B6BA",
            Button: "1D1D1D", Border: "343434", Selected: "193641", Primary: "106581", Accent: "60D5FF", Disabled: "838383"}
        : {Root: "EDF2F8", Sidebar: "E0E8F3", Input: "FFFFFF", Text: "172D46", Muted: "47617A",
            Button: "F9FBFF", Border: "B3C3D7", Selected: "CCDFF6", Primary: "285BA8", Accent: "2257AF", Disabled: "6F8097"}
    app.BackColor := palette.Root
    for divider in edges
        divider.Opt("+Background" . palette.Border)
    sidebar.Opt("+Background" . palette.Sidebar)
    for label in mainLabels
        SetLabelTheme(label, palette.Text, palette.Root)
    for label in mutedLabels
        SetLabelTheme(label, palette.Muted, palette.Root)
    SetLabelTheme(brand, palette.Accent, palette.Sidebar)
    for label in [sideVersion, updateStatus, shortcutHint]
        SetLabelTheme(label, palette.Muted, palette.Sidebar)

    for control in [delayInput, sceneList, nameEdit] {
        control.Opt("+Background" . palette.Input)
        control.SetFont("c" . palette.Text)
    }
    for control in [delayInput, sceneList, nameEdit, bodyEdit, autoPauseBox, autoUpdates]
        try DllCall("UxTheme\SetWindowTheme", "Ptr", control.Hwnd, "WStr", dark ? "DarkMode_Explorer" : "Explorer",
            "Ptr", 0, "Int")
    for control in [autoPauseBox, autoUpdates]
        control.SetFont("c" . palette.Text)

    colour := Rgb(palette.Text)
    format := Buffer(92, 0)  ; CHARFORMATW
    NumPut("UInt", format.Size, "UInt", 0x40000000, format)
    NumPut("UInt", colour, format, 20)
    SendMessage(0x443, 0, Rgb(palette.Input), bodyEdit.Hwnd)
    SendMessage(0x444, 0, format.Ptr, bodyEdit.Hwnd)
    SendMessage(0x444, 4, format.Ptr, bodyEdit.Hwnd)
    SetCaptionTheme(app)
    themeBtn.Text := dark ? "Тема: тёмная" : "Тема: светлая"
    RedrawTheme()
}

SetLabelTheme(control, ink, background) {
    control.SetFont("c" . ink)
    control.Opt("+Background" . background)
}

SetCaptionTheme(window) {
    dark := prefs.Theme = "dark" ? 1 : 0
    try {
        if DllCall("Dwmapi\DwmSetWindowAttribute", "Ptr", window.Hwnd, "UInt", 20, "Int*", &dark, "UInt", 4, "Int")
            DllCall("Dwmapi\DwmSetWindowAttribute", "Ptr", window.Hwnd, "UInt", 19, "Int*", &dark, "UInt", 4, "Int")
    }
}

ApplyDialogTheme(dialog) {
    dialog.BackColor := palette.Root
    SetCaptionTheme(dialog)
    for control in dialog {
        if control.Type = "Text"
            SetLabelTheme(control, palette.Text, palette.Root)
        else
            try DllCall("UxTheme\SetWindowTheme", "Ptr", control.Hwnd, "WStr",
                prefs.Theme = "dark" ? "DarkMode_Explorer" : "Explorer", "Ptr", 0, "Int")
    }
}

RedrawTheme() {
    ; AHK initializes the dialog buttons with standard styles when the window opens.
    for hwnd in buttonStyles {
        style := DllCall("GetWindowLongW", "Ptr", hwnd, "Int", -16, "UInt")
        if (style & 0xF) != 0xB
            SendMessage(0xF4, (style & 0xFFF0) | 0xB, 1, hwnd)
    }
    DllCall("RedrawWindow", "Ptr", app.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x85, "Int")
}

Rgb(hex) {
    number := Integer("0x" . hex)
    return ((number & 0xFF) << 16) | (number & 0xFF00) | ((number >> 16) & 0xFF)
}

; 16-unit outline icons, drawn with the same DPI and contrast as button text.
DrawNavIcon(hdc, name, x, y, scale, ink) {
    static paths := Map(
        "home", [[1,8,8,2,15,8],[3,7,3,14,6,14,6,10,10,10,10,14,13,14,13,7]],
        "keys", [[1,3,15,3,15,13,1,13,1,3],[4,6,5,6],[8,6,9,6],[11,6,12,6],[4,9,5,9],[8,9,9,9],[11,9,12,9],[6,11,10,11]],
        "settings", [[1,4,4,4],[7,4,15,4],[4,2,7,2,7,6,4,6,4,2],[1,11,9,11],[12,11,15,11],[9,9,12,9,12,13,9,13,9,9]],
        "clock", [[5,1,11,1,15,5,15,11,11,15,5,15,1,11,1,5,5,1],[8,4,8,8,11,10]],
        "sun", [[6,5,10,5,11,6,11,10,10,11,6,11,5,10,5,6,6,5],[8,0,8,3],[8,13,8,16],[0,8,3,8],[13,8,16,8],[2,2,4,4],[12,12,14,14],[2,14,4,12],[12,4,14,2]],
        "refresh", [[2,7,3,4,6,2,10,2,14,6],[14,2,14,6,10,6],[14,9,13,12,10,14,6,14,2,10],[2,14,2,10,6,10]],
        "hide", [[8,1,8,11],[4,7,8,11,12,7],[1,11,1,15,15,15,15,11]],
        "info", [[5,1,11,1,15,5,15,11,11,15,5,15,1,11,1,5,5,1],[8,4,8,6],[7,8,8,8,8,12],[6,12,10,12]],
        "save", [[2,2,11,2,14,5,14,14,2,14,2,2],[5,2,5,6,10,6,10,2],[5,14,5,9,11,9,11,14]],
        "play", [[4,2,14,8,4,14,4,2]],
        "trash", [[1,4,15,4],[6,4,6,2,10,2,10,4],[3,4,4,14,12,14,13,4],[7,7,7,12],[9,7,9,12]])
    pen := DllCall("Gdi32\CreatePen", "Int", 0, "Int", Max(1, Round(scale * 1.3)), "UInt", Rgb(ink), "Ptr")
    old := DllCall("Gdi32\SelectObject", "Ptr", hdc, "Ptr", pen, "Ptr")
    try {
        for path in paths[name] {
            coords := Buffer(path.Length * 4)
            for i, v in path
                NumPut("Int", Round((Mod(i, 2) ? x : y) + v * scale), coords, (i - 1) * 4)
            DllCall("Gdi32\Polyline", "Ptr", hdc, "Ptr", coords, "Int", path.Length // 2)
        }
    } finally {
        DllCall("Gdi32\SelectObject", "Ptr", hdc, "Ptr", old)
        DllCall("Gdi32\DeleteObject", "Ptr", pen)
    }
}

DrawStyledButton(wParam, data, *) {
    if !data || !palette || NumGet(data, 0, "UInt") != 4
        return
    hwnd := NumGet(data, A_PtrSize = 8 ? 24 : 20, "Ptr")
    if !buttonStyles.Has(hwnd)
        return
    entry := buttonStyles[hwnd]
    hdc := NumGet(data, A_PtrSize = 8 ? 32 : 24, "Ptr")
    rect := data + (A_PtrSize = 8 ? 40 : 28)
    state := NumGet(data, 16, "UInt")
    pressed := state & 1
    disabled := state & 4
    primary := entry.Role = "primary" && !disabled
    active := entry.Role = section || entry.Role = "delay-" . prefs.Delay
    fill := primary ? palette.Primary : ((active || pressed) ? palette.Selected : palette.Button)
    ink := disabled ? palette.Disabled : (primary ? "FFFFFF" : palette.Text)
    if !disabled && entry.Role = "danger"
        ink := prefs.Theme = "dark" ? "FFA69F" : "A32926"
    fillBrush := DllCall("Gdi32\CreateSolidBrush", "UInt", Rgb(fill), "Ptr")
    edgeBrush := DllCall("Gdi32\CreateSolidBrush", "UInt", Rgb(active ? palette.Accent : palette.Border), "Ptr")
    try {
        DllCall("FillRect", "Ptr", hdc, "Ptr", rect, "Ptr", fillBrush)
        DllCall("FrameRect", "Ptr", hdc, "Ptr", rect, "Ptr", edgeBrush)
        DllCall("Gdi32\SetBkMode", "Ptr", hdc, "Int", 1)
        DllCall("Gdi32\SetTextColor", "Ptr", hdc, "UInt", Rgb(ink))
        font := DllCall("SendMessageW", "Ptr", hwnd, "UInt", 0x31, "Ptr", 0, "Ptr", 0, "Ptr")
        previousFont := font ? DllCall("Gdi32\SelectObject", "Ptr", hdc, "Ptr", font, "Ptr") : 0
        area := Buffer(16)
        DllCall("RtlMoveMemory", "Ptr", area, "Ptr", rect, "UPtr", 16)
        width := NumGet(area, 8, "Int")
        height := NumGet(area, 12, "Int")
        scale := A_ScreenDPI / 96
        iconOnly := entry.Icon != "" && width < 60 * scale
        nav := entry.Icon != "" && (entry.Role = "scenes" || entry.Role = "about" || entry.Role = "options"
            || hwnd = settingsBtn.Hwnd || hwnd = delayLink.Hwnd)
        if entry.Icon != "" {
            size := Buffer(8)
            caption := entry.Control.Text
            DllCall("Gdi32\GetTextExtentPoint32W", "Ptr", hdc, "WStr", caption, "Int", StrLen(caption), "Ptr", size)
            start := iconOnly ? width / 2 - 8 * scale : (nav ? 11 * scale
                : Max(5 * scale, (width - NumGet(size, 0, "Int") - 24 * scale) / 2))
            DrawNavIcon(hdc, entry.Icon, start, height / 2 - 8 * scale, scale, active ? palette.Accent : ink)
            NumPut("Int", Round(start + 24 * scale), area)
        }
        if !iconOnly
            DllCall("DrawTextW", "Ptr", hdc, "WStr", entry.Control.Text, "Int", -1, "Ptr", area,
                "UInt", entry.Icon != "" ? 0x8824 : 0x8825)
        if previousFont
            DllCall("Gdi32\SelectObject", "Ptr", hdc, "Ptr", previousFont)
        if state & 0x10 {
            focusRect := Buffer(16)
            DllCall("RtlMoveMemory", "Ptr", focusRect, "Ptr", rect, "UPtr", 16)
            DllCall("InflateRect", "Ptr", focusRect, "Int", -4, "Int", -4)
            DllCall("DrawFocusRect", "Ptr", hdc, "Ptr", focusRect)
        }
    } finally {
        DllCall("Gdi32\DeleteObject", "Ptr", fillBrush)
        DllCall("Gdi32\DeleteObject", "Ptr", edgeBrush)
    }
    return true
}

ExitFromTray(*) {
    if playing {
        RequestStop()
        return
    }
    if settingsOpen || captureOpen
        return
    if HasDraft()
        app.Show("Restore")
    if CanLeaveDraft()
        ExitApp()
}

UpdateList() {
    global visibleScenes
    visibleScenes := []
    sceneList.Delete()
    for i, scene in scenes {
        if scene.Folder = currentFolder {
            visibleScenes.Push(i)
            sceneList.Add([scene.Name])
        }
    }
    folder := folders[currentFolder]
    folderBtn.Text := (StrLen(folder.Name) > 20 ? SubStr(folder.Name, 1, 19) . "…" : folder.Name) . "   ..."
    libraryTitle.Text := "В папке  ·  " . visibleScenes.Length . (folder.Key != "" ? "   ·   " . KeyLabel(folder.Key) : "")
}

LoadEditor(index) {
    global selected
    selected := index
    sceneList.Choose(SceneRow(index))
    nameEdit.Value := index ? scenes[index].Name : ""
    bodyEdit.Text := index ? StrReplace(scenes[index].Body, "`n", "`r`n") : ""
    SetSceneKey(index ? scenes[index].Key : "")
}

ToggleManualLine(*) {
    hwnd := bodyEdit.Hwnd
    ; RichEdit selection positions count each paragraph break as one character.
    selection := Buffer(8)
    SendMessage(0x434, 0, selection.Ptr, hwnd)  ; EM_EXGETSEL
    caret := NumGet(selection, 0, "Int")
    start := 0
    for line in StrSplit(NormalizeBody(bodyEdit.Text), "`n") {
        if caret <= start + StrLen(line) {
            if Trim(line, " `t") = ""
                break
            removeMark := SubStr(line, 1, StrLen(manualMark)) = manualMark
            NumPut("Int", start, "Int", start + (removeMark ? StrLen(manualMark) : 0), selection)
            SendMessage(0x437, 0, selection.Ptr, hwnd)  ; EM_EXSETSEL
            replacement := removeMark ? "" : manualMark
            SendMessage(0xC2, 1, StrPtr(replacement), hwnd)  ; EM_REPLACESEL
            caret := removeMark ? Max(start, caret - StrLen(manualMark)) : caret + StrLen(manualMark)
            bodyEdit.Focus()
            NumPut("Int", caret, "Int", caret, selection)
            SendMessage(0x437, 0, selection.Ptr, hwnd)
            UpdateButtons()
            return
        }
        start += StrLen(line) + 1
    }
    bodyEdit.Focus()
}

OnEditorCommand(wParam, lParam, *) {
    if IsSet(sceneKey) && lParam = bodyEdit.Hwnd && (wParam >> 16) = 0x300  ; EN_CHANGE
        UpdateButtons()
}

HasDraft() {
    if selected {
        scene := scenes[selected]
        return !(nameEdit.Value == scene.Name && NormalizeBody(bodyEdit.Text) == scene.Body
            && draftKey = scene.Key)
    }
    return nameEdit.Value != "" || bodyEdit.Text != "" || draftKey != ""
}

UpdateButtons() {
    removeFolderBtn.Enabled := !playing && currentFolder > 1
    moveBtn.Enabled := !playing && selected != 0 && folders.Length > 1
    saveBtn.Enabled := !playing && HasDraft()
    deleteBtn.Enabled := !playing && selected != 0
    playBtn.Enabled := !playing && Trim(bodyEdit.Text, " `t`r`n") != ""
}

SetIdleStatus() {
    status.Text := visibleScenes.Length
        ? (prefs.AutoPause ? "Меню Esc определяется автоматически перед запуском." : "Распознавание меню Esc выключено. Запускайте отыгровку из игры.")
        : "Список пуст. Введите название и строки отыгровки, затем нажмите «Сохранить»."
}

CanLeaveDraft() {
    if !HasDraft()
        return true
    answer := MsgBox("Сохранить изменения в отыгровке?", "Отыгровки гражданина",
        "YesNoCancel Icon? Default1 Owner" . app.Hwnd)
    if answer = "Yes"
        return SaveScene()
    return answer = "No"
}

OnSelect(*) {
    target := sceneList.Value ? visibleScenes[sceneList.Value] : 0
    if !target || target = selected
        return
    if CanLeaveDraft() {
        LoadEditor(target)
        SetIdleStatus()
    } else {
        sceneList.Choose(SceneRow(selected))
    }
}

NewScene(*) {
    if !CanLeaveDraft()
        return
    LoadEditor(0)
    status.Text := "Новая отыгровка. Введите название и строки для чата."
    nameEdit.Focus()
}

SaveScene(*) {
    global scenes
    name := Trim(nameEdit.Value, " `t")
    body := NormalizeBody(bodyEdit.Text)
    if name = "" || !ChatLines(body).Length {
        MsgBox("Введите название и хотя бы одну строку для чата.", "Отыгровки гражданина",
            "Icon! Owner" . app.Hwnd)
        return false
    }

    updated := scenes.Clone()
    index := selected
    scene := {Name: name, Body: body, Key: draftKey, Folder: currentFolder}
    if index {
        updated[index] := scene
    } else {
        updated.Push(scene)
        index := updated.Length
    }
    try {
        ValidateBindings(prefs, updated)
    } catch Error as err {
        MsgBox(err.Message, "Отыгровки гражданина", "Icon! Owner" . app.Hwnd)
        return false
    }
    if !CommitScenes(updated)
        return false
    scenes := updated
    RegisterBindings()
    UpdateList()
    LoadEditor(index)
    status.Text := "Сохранено — " . name
    return true
}

DeleteScene(*) {
    global scenes
    if !selected
        return
    answer := MsgBox("Удалить отыгровку «" . scenes[selected].Name . "»?", "Отыгровки гражданина",
        "YesNo Icon? Default2 Owner" . app.Hwnd)
    if answer != "Yes"
        return
    updated := scenes.Clone()
    updated.RemoveAt(selected)
    if !CommitScenes(updated)
        return
    scenes := updated
    RegisterBindings()
    row := SceneRow(selected)
    UpdateList()
    LoadEditor(visibleScenes.Length ? visibleScenes[Min(row, visibleScenes.Length)] : 0)
    SetIdleStatus()
}

NormalizeBody(body) {
    return StrReplace(StrReplace(body, "`r`n", "`n"), "`r", "`n")
}

EncodeField(value) {
    return StrReplace(StrReplace(StrReplace(value, "%", "%25"), "`t", "%09"), "`n", "%0A")
}

DecodeField(value) {
    return StrReplace(StrReplace(StrReplace(value, "%0A", "`n"), "%09", "`t"), "%25", "%")
}

LoadScenes() {
    global folders
    if !FileExist(dataFile)
        return []
    rows := StrSplit(FileRead(dataFile, "UTF-8"), "`n", "`r")
    header := rows.RemoveAt(1)
    if header = "CivilRP 4" {
        groups := []
        items := []
        for row in rows {
            if row = ""
                continue
            fields := StrSplit(row, "`t")
            if fields.Length = 3 && fields[1] = "F" && fields[2] != ""
                groups.Push({Name: DecodeField(fields[2]), Key: fields[3]})
            else if fields.Length = 5 && fields[1] = "S" && fields[2] != "" && fields[3] != ""
                && IsInteger(fields[5]) && fields[5] >= 1 && fields[5] <= groups.Length
                items.Push({Name: DecodeField(fields[2]), Body: DecodeField(fields[3]), Key: fields[4], Folder: Integer(fields[5])})
            else
                throw Error("Повреждены данные папок или отыгровок.")
        }
        if !groups.Length
            throw Error("Отсутствует список папок.")
        folders := groups
        return items
    }
    if header != "CivilRP 1" && header != "CivilRP 2" && header != "CivilRP 3"
        throw Error("Неизвестный формат файла отыгровок.")
    version := Integer(SubStr(header, -1))
    columnCount := [2, 4, 3][version]
    loaded := []
    for row in rows {
        if row = ""
            continue
        fields := StrSplit(row, "`t")
        if fields.Length != columnCount || fields[1] = "" || fields[2] = ""
            throw Error("Повреждена строка в файле отыгровок.")
        body := DecodeField(fields[2])
        key := ""
        if version = 2 {
            key := fields[4]
            body := ConvertLegacyScene(body, fields[3] = "1")
        } else if version = 3 {
            key := fields[3]
        }
        loaded.Push({Name: DecodeField(fields[1]), Body: body, Key: key, Folder: 1})
    }
    return loaded
}

ConvertLegacyScene(body, leaveLast) {
    rows := StrSplit(body, "`n")
    for index, row in rows {
        if InStr(row, "{ник}")
            rows[index] := manualMark . Trim(StrReplace(row, "{ник}"), " `t")
    }
    if leaveLast {
        index := rows.Length
        while index && Trim(rows[index], " `t") = ""
            index -= 1
        if index && SubStr(rows[index], 1, StrLen(manualMark)) != manualMark
            rows[index] := manualMark . rows[index]
    }
    text := ""
    for index, row in rows
        text .= (index = 1 ? "" : "`n") . row
    return text
}

LoadPreferences() {
    if !FileExist(prefsFile)
        return {Menu: "F8", Play: "F10", Stop: "F9", AutoPause: 1, Delay: 1500, AutoUpdate: 1, Theme: "dark"}
    fields := StrSplit(RTrim(FileRead(prefsFile, "UTF-8"), "`r`n"), "`t")
    if (fields.Length < 4 || fields.Length > 7) || !(fields[4] ~= "^(0|1|auto|off)$")
        throw Error("Повреждён файл настроек.")
    raw := fields.Length >= 5 ? fields[5] : "2"
    if RegExMatch(raw, "^([0-9]{1,7})ms$", &match) && Integer(match[1]) <= 3600000
        delay := Integer(match[1])
    else if raw ~= "^[123]$"
        delay := intervals[Integer(raw)]  ; legacy preset number
    else
        throw Error("Недопустимый интервал отправки.")
    autoUpdate := fields.Length >= 6 ? Integer(fields[6]) : 1
    if autoUpdate != 0 && autoUpdate != 1
        throw Error("Недопустимая настройка автообновления.")
    theme := fields.Length = 7 ? fields[7] : "dark"
    if theme != "dark" && theme != "light"
        throw Error("Недопустимая тема оформления.")
    ; Both old manual states (0/1) upgrade to detection. Explicit opt-out is "off".
    return {Menu: fields[1], Play: fields[2], Stop: fields[3], AutoPause: (fields[4] != "off"),
        Delay: delay, AutoUpdate: autoUpdate, Theme: theme}
}

CommitPreferences(settings) {
    WriteData(prefsFile, settings.Menu . "`t" . settings.Play . "`t" . settings.Stop . "`t" . (settings.AutoPause ? "auto" : "off") . "`t" . settings.Delay . "ms"
        . "`t" . settings.AutoUpdate . "`t" . settings.Theme . "`n")
}

CommitScenes(updated, groups := unset) {
    if !IsSet(groups)
        groups := folders
    text := "CivilRP 4`n"
    for folder in groups
        text .= "F`t" . EncodeField(folder.Name) . "`t" . folder.Key . "`n"
    for scene in updated
        text .= "S`t" . EncodeField(scene.Name) . "`t" . EncodeField(scene.Body) . "`t" . scene.Key . "`t" . scene.Folder . "`n"
    try {
        if FileExist(dataFile) && !FileExist(dataFile . ".pre44") && SubStr(FileRead(dataFile, "UTF-8"), 1, 9) != "CivilRP 4"
            FileCopy(dataFile, dataFile . ".pre44")
        WriteData(dataFile, text)
        return true
    } catch Error as err {
        MsgBox("Не удалось сохранить отыгровки.`n" . err.Message, "Отыгровки гражданина",
            "Iconx Owner" . app.Hwnd)
        return false
    }
}

WriteData(path, text) {
    temp := path . ".tmp"
    try {
        DirCreate(dataDir)
        handle := FileOpen(temp, "w", "UTF-8-RAW")
        try {
            if handle.Write(text) != StrPut(text, "UTF-8") - 1
                throw Error("Запись файла прервалась.")
        } finally {
            handle.Close()
        }
        if !DllCall("MoveFileExW", "Str", temp, "Str", path, "UInt", 0x9, "Int")
            throw OSError()
    } finally {
        if FileExist(temp)
            try FileDelete(temp)
    }
}

IsGame(hwnd) {
    if !hwnd
        return false
    try {
        process := WinGetProcessName("ahk_id " . hwnd)
        if !(process ~= "i)^javaw?\.exe$")
            return false
        className := WinGetClass("ahk_id " . hwnd)
        title := WinGetTitle("ahk_id " . hwnd)
        return className ~= "i)^(GLFW30|LWJGL)$" || InStr(title, "Minecraft")
    } catch TargetError {
        return false
    }
}

FindGame() {
    if IsGame(gameWindow)
        return gameWindow
    found := 0
    for hwnd in WinGetList() {
        if !IsGame(hwnd)
            continue
        if found
            return 0
        found := hwnd
    }
    return found
}

ChatLines(body) {
    lines := []
    for number, raw in StrSplit(NormalizeBody(body), "`n") {
        manual := SubStr(raw, 1, StrLen(manualMark)) = manualMark
        line := Trim(manual ? SubStr(raw, StrLen(manualMark) + 1) : raw, " `t")
        if line = ""
            continue
        if manual && SubStr(line, 1, 1) = "/" && StrLen(line) < 256
            line .= " "
        lines.Push({Text: line, Manual: manual, Number: number})
    }
    return lines
}

; GLFW hides the system cursor during normal play. A visible cursor can mean
; chat, inventory, settings or pause, so never use visibility alone to send Esc.
GameCursorVisible() {
    info := Buffer(16 + A_PtrSize, 0)
    NumPut("UInt", info.Size, info)
    if !DllCall("GetCursorInfo", "Ptr", info)
        throw Error("Не удалось проверить курсор Minecraft.")
    return (NumGet(info, 4, "UInt") & 1) && NumGet(info, 8, "Ptr")
}

PrepareGame(hwnd) {
    WaitForGame(hwnd, 250)
    if !prefs.AutoPause
        return
    ; Look for two consecutive matching frames after the game regains focus.
    previous := ""
    Loop 4 {
        paused := PauseMenuVisible(hwnd)
        CheckGame(hwnd)
        state := paused ? "pause" : (GameCursorVisible() ? "other" : "game")
        if state = previous {
            if state = "game"
                return
            if state = "pause" {
                SendEvent("{Esc}")
                WaitForGame(hwnd, 200)
                ; Wait for mouse capture and a frame without the buttons. No second Esc.
                Loop 14 {
                    if !GameCursorVisible() && !PauseMenuVisible(hwnd)
                        return
                    WaitForGame(hwnd, 75)
                }
                throw Error("Меню не закрылось. Вернитесь в игру и повторите запуск.")
            }
        }
        previous := state
        WaitForGame(hwnd, 65)
    }
    throw Error("Закройте чат или другое меню Minecraft и повторите запуск.")
}

PauseMenuVisible(hwnd) {
    CheckGame(hwnd)
    WinGetClientPos(&x, &y, &w, &h, hwnd)
    ; Work only on the part of the active game containing the pause buttons.
    ; The scratch bitmap never leaves memory.
    maxScale := Min(Ceil(w / 300), Ceil(h / 220), 16)
    if w < 220 || h < 170 || maxScale < 1
        return false
    half := Min(w // 2, maxScale * 107)
    top := h // 8
    width := 2 * half
    height := h - top
    bits := 0, dc := 0, bitmap := 0, previous := 0
    screen := DllCall("GetDC", "Ptr", 0, "Ptr")
    if !screen
        throw Error("Не удалось проверить окно Minecraft.")
    try {
        dc := DllCall("Gdi32\CreateCompatibleDC", "Ptr", screen, "Ptr")
        header := Buffer(40, 0)
        NumPut("UInt", 40, "Int", width, "Int", -height, "UShort", 1, "UShort", 32, header)
        bitmap := DllCall("Gdi32\CreateDIBSection", "Ptr", screen, "Ptr", header, "UInt", 0,
            "Ptr*", &bits, "Ptr", 0, "UInt", 0, "Ptr")
        if !dc || !bitmap || !bits
            throw Error("Не удалось проверить окно Minecraft.")
        previous := DllCall("Gdi32\SelectObject", "Ptr", dc, "Ptr", bitmap, "Ptr")
        if !previous || !DllCall("Gdi32\BitBlt", "Ptr", dc, "Int", 0, "Int", 0,
            "Int", width, "Int", height, "Ptr", screen, "Int", x + w // 2 - half,
            "Int", y + top, "UInt", 0x00CC0020)
            throw Error("Не удалось проверить окно Minecraft.")
        DllCall("Gdi32\GdiFlush")
        CheckGame(hwnd)
        return MatchPauseLayout(bits, width, height, maxScale)
    } finally {
        if previous
            DllCall("Gdi32\SelectObject", "Ptr", dc, "Ptr", previous)
        if bitmap
            DllCall("Gdi32\DeleteObject", "Ptr", bitmap)
        if dc
            DllCall("Gdi32\DeleteDC", "Ptr", dc)
        DllCall("ReleaseDC", "Ptr", 0, "Ptr", screen)
    }
}

; The Java pause screen has a wide return button, pairs of narrower
; buttons spaced 24 GUI units apart, then a wide disconnect button.
; Sample the outlines and bevels, independently of language and text.
MatchPauseLayout(bits, width, height, maxScale) {
    center := width // 2
    Loop maxScale {
        s := A_Index
        if 105 * s > center || 91 * s > height
            break
        stride := width * 4
        step := stride * s
        start := bits + (s // 2) * stride + center * 4
        limit := Min(height // 2, height - 91 * s)
        Loop limit {
            row := start + (A_Index - 1) * stride
            if !ButtonEdge(row - 84 * s * 4, step)
                continue
            if !WideButton(row, step, s)
                continue
            pairs := 0
            Loop 4 {
                nextRow := row + A_Index * 24 * step
                if nextRow + 19 * step >= bits + height * stride
                    break
                if !SplitButtons(nextRow, step, s) {
                    if pairs >= 2 && WideButton(nextRow, step, s)
                        return true
                    break
                }
                pairs += 1
            }
        }
    }
    return false
}

PixelLevel(addr) {
    rgb := NumGet(addr, 0, "UInt")
    return ((rgb & 255) + ((rgb >> 8) & 255) * 2 + ((rgb >> 16) & 255)) >> 2
}

ButtonEdge(addr, step) {
    top := PixelLevel(addr)
    bottom := PixelLevel(addr + 19 * step)
    if Abs(top - bottom) > 40
        return false
    upper := PixelLevel(addr + 3 * step)
    lower := PixelLevel(addr + 16 * step)
    ; RPM has a light grey outline on charcoal buttons. Vanilla uses a
    ; black outline, or a white outline on the hovered button.
    a := upper - top
    b := lower - bottom
    return Abs(upper - lower) < 65 && ((a >= 18 && b >= 18) || (a <= -8 && b <= -8))
}

WideButton(row, step, s) {
    for x in [-91, -55, -22, 0, 22, 55, 91]
        if !ButtonEdge(row + x * s * 4, step)
            return false
    return true
}

SplitButtons(row, step, s) {
    for x in [-90, -62, -17, 17, 62, 90]
        if !ButtonEdge(row + x * s * 4, step)
            return false
    ; A narrow central gap has two inner vertical borders. Check for both
    ; to distinguish two buttons from a stack of full-width menu rows.
    for offset in [0, -(s // 2), -1, 1] {
        for gap in [4, 2] {
            mid := row + 4 * offset + 4 * step
            edge := 4 * (gap * s + s // 2)
            if ButtonSide(mid - edge - 4, -12 * s) && ButtonSide(mid + edge, 12 * s)
                return true
        }
    }
    return false
}

ButtonSide(p, inward) {
    border := PixelLevel(p)
    return Abs(border - PixelLevel(p + inward)) >= 8
}

PlayScene(body) {
    global playing, stopRequested, gameWindow, manualWindow, manualResult
    if playing || settingsOpen || captureOpen
        return
    lines := ChatLines(body)
    if !lines.Length
        return
    for line in lines {
        if StrLen(line.Text) > 256 {
            status.Text := "Строка №" . line.Number . " длиннее 256 символов."
            app.Show()
            return
        }
    }

    active := WinExist("A")
    if IsGame(active)
        gameWindow := active
    hwnd := FindGame()
    if !hwnd {
        status.Text := "Откройте Minecraft и нажмите " . KeyLabel(prefs.Menu) . " в нужном окне."
        return
    }

    interval := prefs.Delay
    chatOpen := false
    sent := 0
    playing := true
    stopRequested := false
    UpdateButtons()
    try {
        MinimizeEditor()
        WinActivate("ahk_id " . hwnd)
        if !WinWaitActive("ahk_id " . hwnd, , 2)
            throw Error("Не удалось переключиться в Minecraft.")
        PrepareGame(hwnd)
        for index, line in lines {
            CheckGame(hwnd)
            SendEvent("{sc014}")
            chatOpen := true
            WaitForGame(hwnd, 230)
            if line.Manual {
                manualResult := ""
                manualWindow := hwnd
                chatOpen := false
            }
            PasteLine(hwnd, line.Text)
            if line.Manual {
                status.Text := "Строка №" . line.Number . " в чате. Выбери игрока через Tab и нажми Enter."
                while manualResult = ""
                    WaitForGame(hwnd, 35)
                manualWindow := 0
                if manualResult = "cancelled" {
                    status.Text := "Отыгровка остановлена. Отправлено строк: " . sent . "."
                    return
                }
                CheckGame(hwnd)
            } else {
                SendEvent("{Enter}")
                chatOpen := false
            }
            sent += 1
            if index < lines.Length
                WaitForGame(hwnd, interval)
        }
        status.Text := "Воспроизведение завершено. Отправлено строк: " . sent . "."
    } catch Error as err {
        if chatOpen && WinActive("ahk_id " . hwnd)
            SendEvent("{Esc}")
        status.Text := err.Message . " Отправлено строк: " . sent . " из " . lines.Length . "."
        if !stopRequested && WinActive("ahk_id " . hwnd)
            app.Show()
    } finally {
        manualWindow := 0
        playing := false
        UpdateButtons()
    }
}

PasteLine(hwnd, text) {
    savedClipboard := ClipboardAll()
    sequence := -1
    try {
        A_Clipboard := text
        sequence := DllCall("GetClipboardSequenceNumber", "UInt")
        if !ClipWait(0.5)
            throw Error("Не удалось подготовить текст для вставки.")
        CheckGame(hwnd)
        if sequence != DllCall("GetClipboardSequenceNumber", "UInt")
            throw Error("Буфер обмена изменился во время вставки.")
        SendEvent("{Ctrl down}{sc02F}{Ctrl up}")
        WaitForGame(hwnd, 140)
    } finally {
        if sequence != -1 && sequence = DllCall("GetClipboardSequenceNumber", "UInt")
            try A_Clipboard := savedClipboard
    }
}

FinishManual(result) {
    global manualResult
    if manualResult = ""
        manualResult := result
}

CheckGame(hwnd) {
    if stopRequested
        throw Error("Воспроизведение остановлено.")
    if !WinActive("ahk_id " . hwnd)
        throw Error("Minecraft потерял фокус. Воспроизведение остановлено.")
}

WaitForGame(hwnd, milliseconds) {
    deadline := A_TickCount + milliseconds
    loop {
        CheckGame(hwnd)
        remaining := deadline - A_TickCount
        if remaining <= 0
            return
        Sleep(Min(25, remaining))
    }
}

RequestStop(*) {
    global stopRequested
    stopRequested := true
}

SceneRow(index) {
    for row, id in visibleScenes
        if id = index
            return row
    return 0
}

ShowFolder(i, index := 0) {
    global currentFolder
    currentFolder := i
    UpdateList()
    LoadEditor(index ? index : (visibleScenes.Length ? visibleScenes[1] : 0))
    SetIdleStatus()
}

FolderMenu(*) {
    ChooseFolder(false)
}

MoveMenu(*) {
    ChooseFolder(true)
}

ChooseFolder(moving) {
    choices := Menu()
    for i, folder in folders {
        label := i . ". " . StrReplace(folder.Name, "&", "&&")
        choices.Add(label, SelectFolder.Bind(i, moving))
        if i = currentFolder {
            choices.Check(label)
            choices.Disable(label)
        }
    }
    choices.Show()
}

SelectFolder(i, moving, *) {
    global scenes
    if !CanLeaveDraft()
        return
    if !moving {
        ShowFolder(i)
        return
    }
    if !selected
        return
    updated := scenes.Clone()
    updated[selected] := scenes[selected].Clone()
    updated[selected].Folder := i
    if CommitScenes(updated) {
        scenes := updated
        ShowFolder(i, selected)
    }
}

FolderDialog(adding, *) {
    global settingsOpen
    if settingsOpen || playing || !CanLeaveDraft()
        return
    settingsOpen := true
    id := adding ? folders.Length + 1 : currentFolder
    draft := adding ? {Name: "", Key: ""} : folders[id].Clone()
    dialog := Gui("+Owner" . app.Hwnd . " -MinimizeBox -MaximizeBox", adding ? "Новая папка" : "Настройки папки")
    dialog.SetFont("s10", "Segoe UI")
    dialog.AddText("w370", "Название папки")
    field := dialog.AddEdit("xm w370 Limit32", draft.Name)
    field.Enabled := id != 1
    dialog.AddText("xm y+16 w370", "Бинд для открытия списка в Minecraft")
    button := dialog.AddButton("xm w370 h34", KeyLabel(draft.Key))
    button.OnEvent("Click", (*) => CaptureKey(dialog, Assign, true))
    dialog.AddButton("xm y+22 w114 h32 Default", "Сохранить").OnEvent("Click", Save)
    dialog.AddButton("x+8 yp w108 h32", "Отмена").OnEvent("Click", Cancel)
    if !adding && id > 1
        dialog.AddButton("x+14 yp w126 h32", "Удалить папку").OnEvent("Click", Remove)
    dialog.OnEvent("Close", Cancel)
    dialog.OnEvent("Escape", Cancel)
    ApplyDialogTheme(dialog)
    field.Opt("+Background" . palette.Input)
    field.SetFont("c" . palette.Text)
    app.Opt("+Disabled")
    dialog.Show()

    Assign(key) {
        draft.Key := key
        button.Text := KeyLabel(key)
    }

    Cancel(*) {
        CloseSettings(dialog)
    }

    Save(*) {
        global folders
        draft.Name := Trim(field.Value, " `t")
        if draft.Name = "" {
            MsgBox("Введите название папки.", "CivilRP", "Owner" . dialog.Hwnd)
            return
        }
        for i, item in folders {
            if i != id && item.Name = draft.Name {
                MsgBox("Папка с таким названием уже есть.", "CivilRP", "Owner" . dialog.Hwnd)
                return
            }
        }
        groups := folders.Clone()
        if adding
            groups.Push(draft)
        else
            groups[id] := draft
        try ValidateBindings(prefs, scenes, groups)
        catch Error as err {
            MsgBox(err.Message, "CivilRP", "Icon! Owner" . dialog.Hwnd)
            return
        }
        if CommitScenes(scenes, groups) {
            folders := groups
            RegisterBindings()
            Cancel()
            ShowFolder(id, adding ? 0 : selected)
        }
    }

    Remove(*) {
        if RemoveFolder(id, dialog) {
            Cancel()
            ShowFolder(1, selected)
        }
    }
}

DeleteCurrentFolder(*) {
    if currentFolder <= 1 || playing || settingsOpen || captureOpen
        return
    if !CanLeaveDraft()
        return
    if RemoveFolder(currentFolder, app)
        ShowFolder(1, selected)
}

RemoveFolder(id, owner) {
    global folders, scenes
    if id <= 1 || id > folders.Length
        return false
    count := 0
    for scene in scenes
        if scene.Folder = id
            count += 1
    message := "Удалить папку «" . folders[id].Name . "»?"
    if count
        message .= "`n`nОтыгровки (" . count . ") перейдут в «Без папки». Их бинды сохранятся."
    if folders[id].Key != ""
        message .= "`nБинд папки " . KeyLabel(folders[id].Key) . " освободится."
    if MsgBox(message, "Удаление папки", "YesNo Icon? Default2 Owner" . owner.Hwnd) != "Yes"
        return false
    groups := folders.Clone()
    groups.RemoveAt(id)
    updated := []
    for scene in scenes {
        item := scene.Clone()
        if item.Folder >= id
            item.Folder := item.Folder = id ? 1 : item.Folder - 1
        updated.Push(item)
    }
    if !CommitScenes(updated, groups)
        return false
    folders := groups
    scenes := updated
    RegisterBindings()
    return true
}

; Use a separate foreground picker. The main editor stays hidden.
OpenQuick(i, *) {
    global quick, gameWindow
    hwnd := WinExist("A")
    if !IsGame(hwnd) || quick || playing
        return
    gameWindow := hwnd
    ids := []
    for index, scene in scenes
        if scene.Folder = i
            ids.Push(index)
    ; Only wait when auto-repeat could immediately choose or cancel a row.
    trigger := RegExReplace(folders[i].Key, "^[!^+#]+")
    if trigger ~= "i)^([1-9]|sc001|sc01C|sc11C)$"
        KeyWait(trigger)
    if !WinActive("ahk_id " . hwnd) || playing || quick
        return
    panel := Gui("+AlwaysOnTop -MinimizeBox -MaximizeBox", "CivilRP — " . folders[i].Name)
    panel.OnEvent("Close", CloseQuick)
    panel.OnEvent("Escape", CloseQuick)
    SetCaptionTheme(panel)
    panel.BackColor := palette.Root
    panel.MarginX := 12
    panel.MarginY := 12
    panel.SetFont("s12 w650 c" . palette.Text, "Segoe UI")
    panel.AddText("xm w328 h28 +0x8000 +0x80", folders[i].Name)
    panel.SetFont("s10 norm c" . palette.Text)
    rows := []
    if !ids.Length
        panel.AddText("xm y+8 w328 h32", "В этой папке пока нет отыгровок.")
    Loop Min(ids.Length, 9) {
        row := panel.AddText("xm y+3 w328 h32 +0x200 +0x8000 +0x80 Background" . palette.Input)
        row.OnEvent("Click", PickQuick.Bind(A_Index))
        rows.Push(row)
    }
    panel.SetFont("s9 c" . palette.Muted)
    hint := panel.AddText("xm y+12 w328 h22", "")
    Critical("On")
    MinimizeEditor()
    quick := {Panel: panel, Ids: ids, Rows: rows, Hint: hint, Pos: 1, Start: 1, Game: hwnd, Misses: 0}
    DrawQuick()
    try {
        panel.Show("AutoSize Center")
        try PlaceQuick(quick)
        WinActivate(panel.Hwnd)
        SetTimer(CheckQuick, 200)
    } catch Error {
        CloseQuick()
        TrayTip("Не удалось показать список. Попробуйте оконный режим Minecraft.", "CivilRP")
    }
}

PlaceQuick(q) {
    WinGetClientPos(&x, &y, &w, &h, "ahk_id " . q.Game)
    ; Use physical window bounds for both windows, including monitors left of the primary.
    bounds := Buffer(16)
    if !DllCall("GetWindowRect", "Ptr", q.Panel.Hwnd, "Ptr", bounds)
        throw OSError()
    pw := NumGet(bounds, 8, "Int") - NumGet(bounds, 0, "Int")
    ph := NumGet(bounds, 12, "Int") - NumGet(bounds, 4, "Int")
    monitor := DllCall("MonitorFromWindow", "Ptr", q.Game, "UInt", 2, "Ptr")
    info := Buffer(40, 0)
    NumPut("UInt", 40, info)
    if !DllCall("GetMonitorInfoW", "Ptr", monitor, "Ptr", info)
        throw OSError()
    left := NumGet(info, 4, "Int")
    top := NumGet(info, 8, "Int")
    right := NumGet(info, 12, "Int")
    bottom := NumGet(info, 16, "Int")
    px := Max(left, Min(right - pw, x + (w - pw) // 2))
    py := Max(top, Min(bottom - ph, y + (h - ph) // 2))
    ; HWND_TOPMOST, SWP_SHOWWINDOW | SWP_NOACTIVATE | SWP_NOSIZE
    if !DllCall("SetWindowPos", "Ptr", q.Panel.Hwnd, "Ptr", -1, "Int", px, "Int", py,
        "Int", 0, "Int", 0, "UInt", 0x51)
        throw OSError()
}

QuickActive() {
    return quick && (WinActive("ahk_id " . quick.Game) || WinActive("ahk_id " . quick.Panel.Hwnd))
}

DrawQuick(step := 0) {
    if !quick
        return
    q := quick
    count := q.Ids.Length
    if !count {
        q.Hint.Text := "Esc   Закрыть"
        return
    }
    q.Pos := Mod(q.Pos - 1 + step + count, count) + 1
    q.Start := ((q.Pos - 1) // 9) * 9 + 1
    for n, row in q.Rows {
        i := q.Start + n - 1
        active := i = q.Pos
        row.Opt("+Background" . (active ? palette.Primary : palette.Input))
        row.SetFont(active ? "cFFFFFF" : "c" . palette.Text)
        row.Text := i > count ? "" : "   " . n . "     " . scenes[q.Ids[i]].Name
        row.Redraw()
    }
    q.Hint.Text := "Стрелки   ·   Enter запуск   ·   Esc выход     " . q.Pos . "/" . count
}

CheckQuick() {
    if !quick
        return
    if !IsGame(quick.Game) {
        CloseQuick()
        return
    }
    ; Ignore transient focus changes while Windows switches foreground windows.
    if QuickActive()
        quick.Misses := 0
    else if ++quick.Misses >= 4
        CloseQuick()
}

CloseQuick(*) {
    global quick
    if !quick
        return
    SetTimer(CheckQuick, 0)
    q := quick
    restore := WinActive("ahk_id " . q.Panel.Hwnd)
    quick := 0
    q.Panel.Destroy()
    if restore && IsGame(q.Game) {
        try {
            WinActivate(q.Game)
            WinWaitActive(q.Game, , 1)
        }
    }
}

PickQuick(number := 0, *) {
    if !QuickActive()
        return
    q := quick
    i := number ? q.Start + number - 1 : q.Pos
    if i > q.Ids.Length
        return
    CloseQuick()
    if WinActive("ahk_id " . q.Game)
        PlaySaved(q.Ids[i])
}

#HotIf QuickActive()
Up::DrawQuick(-1)
Down::DrawQuick(1)
Esc::CloseQuick()
Enter::PickQuick()
NumpadEnter::PickQuick()
1::PickQuick(1)
2::PickQuick(2)
3::PickQuick(3)
4::PickQuick(4)
5::PickQuick(5)
6::PickQuick(6)
7::PickQuick(7)
8::PickQuick(8)
9::PickQuick(9)
#HotIf
