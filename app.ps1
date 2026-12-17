$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System.Runtime.InteropServices;
public static class KeysAPI {
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int key);
}
'@
[void][KeysAPI]::SetProcessDPIAware()
[Windows.Forms.Application]::EnableVisualStyles()
$form=New-Object Windows.Forms.Form
$form.Text='PC Translate'
$form.StartPosition='CenterScreen'
$form.FormBorderStyle='FixedSingle'
$form.MaximizeBox=$false
$form.BackColor='WhiteSmoke'
$form.Font=New-Object Drawing.Font('Segoe UI',11)
$form.ClientSize=New-Object Drawing.Size(610,410)
function ui($kind,$text,$x,$y,$w,$h){
 $c=New-Object "Windows.Forms.$kind"
 $c.SetBounds($x,$y,$w,$h)
 $c.Text=$text
 if($kind -eq 'Button'){
  $c.FlatStyle='Flat'; $c.BackColor='#175B66'; $c.ForeColor='White'
 }
 $form.Controls.Add($c)
 return $c
}
$title=ui Label 'PC Translate' 24 16 560 48
$title.Width=310
$title.Font=New-Object Drawing.Font('Segoe UI',21,[Drawing.FontStyle]::Bold)
$title.ForeColor='#175B66'
if([IO.Path]::GetFileName($env:PCT_EXE) -ne 'PCTranslate.exe'){
 $form.Text='تثبيت PC Translate'
 $null=ui Label 'اختر مجلد التثبيت' 24 77 555 30
 $dir=ui TextBox "$env:LOCALAPPDATA\Programs\PC Translate" 24 110 450 32
 $browse=ui Button 'تصفح' 480 107 106 35
 $browse.Add_Click({
  $dlg=New-Object Windows.Forms.FolderBrowserDialog
  if($dlg.ShowDialog() -eq 'OK'){$dir.Text=Join-Path $dlg.SelectedPath 'PC Translate'}
  $dlg.Dispose()
 })
 $desktop=ui CheckBox 'إنشاء اختصار على سطح المكتب' 24 165 555 32
 $desktop.Checked=$true
 $startup=ui CheckBox 'تشغيل تلقائي عند تسجيل الدخول إلى ويندوز' 24 205 555 32
 $null=ui Label 'تُقرأ الصورة محليًا ويُرسل النص إلى ترجمة Google عند طلب الترجمة' 24 264 555 58
 $install=ui Button 'تثبيت وتشغيل' 24 337 562 48
 $install.Add_Click({try{
  $folder=[IO.Directory]::CreateDirectory($dir.Text).FullName
  $exe=Join-Path $folder 'PCTranslate.exe'
  [IO.File]::Copy($env:PCT_EXE,$exe,$true)
  $shell=New-Object -ComObject WScript.Shell
  foreach($place in 'Programs','Desktop','Startup'){
   $link=Join-Path ([Environment]::GetFolderPath($place)) 'PC Translate.lnk'
   if(($place -eq 'Desktop' -and !$desktop.Checked) -or ($place -eq 'Startup' -and !$startup.Checked)){
    if((Test-Path $link) -and $shell.CreateShortcut($link).TargetPath -eq $exe){Remove-Item -LiteralPath $link}
    continue
   }
   $shortcut=$shell.CreateShortcut($link); $shortcut.TargetPath=$exe
   if($place -eq 'Startup'){$shortcut.Arguments='/tray'}
   $shortcut.Save()
  }
  Start-Process -FilePath $exe; $form.Close()
 }catch{[void][Windows.Forms.MessageBox]::Show($_.Exception.Message)}})
 # Hold Shift when opening setup to customize installation.
 if(!([Windows.Forms.Control]::ModifierKeys -band [Windows.Forms.Keys]::Shift)){
  $form.Add_Shown({$install.PerformClick()})
 }
 [void]$form.ShowDialog(); return
}
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$ocr=[Windows.Media.Ocr.OcrEngine,Windows.Foundation,ContentType=WindowsRuntime]
$decoder=[Windows.Graphics.Imaging.BitmapDecoder,Windows.Foundation,ContentType=WindowsRuntime]
$bitmap=[Windows.Graphics.Imaging.SoftwareBitmap,Windows.Foundation,ContentType=WindowsRuntime]
$resultType=[Windows.Media.Ocr.OcrResult,Windows.Foundation,ContentType=WindowsRuntime]
$method=[System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.IsGenericMethod -and $_.GetParameters().Count -eq 1 -and $_.GetGenericArguments().Count -eq 1 } | Select-Object -First 1
function waitResult($op,$type){
 $task=$method.MakeGenericMethod($type).Invoke($null,@($op))
 $task.GetAwaiter().GetResult()
}
function scan($language){
 $engine=$ocr::TryCreateFromLanguage($language)
 $r=[Windows.Forms.SystemInformation]::VirtualScreen
 $img=New-Object Drawing.Bitmap($r.Width,$r.Height)
 $g=[Drawing.Graphics]::FromImage($img)
 $mem=New-Object IO.MemoryStream
 $soft=$stream=$null
 try{
  $g.CopyFromScreen($r.Location,[Drawing.Point]::Empty,$r.Size)
  $img.Save($mem,[Drawing.Imaging.ImageFormat]::Png); $mem.Position=0
  $stream=[IO.WindowsRuntimeStreamExtensions]::AsRandomAccessStream($mem)
  $d=waitResult ($decoder::CreateAsync($stream)) $decoder
  $soft=waitResult ($d.GetSoftwareBitmapAsync()) $bitmap
  $result=waitResult ($engine.RecognizeAsync($soft)) $resultType
  $result.Lines.Text -join "`r`n"
 }finally{
  if($soft){$soft.Dispose()}; if($stream){$stream.Dispose()}
  $mem.Dispose(); $g.Dispose(); $img.Dispose()
 }
}
$form.ClientSize=New-Object Drawing.Size(610,615)
$null=ui Label 'لغة النص على الشاشة' 24 72 265 28
$null=ui Label 'الترجمة إلى' 316 72 270 28
$src=ui ComboBox '' 24 102 270 32
$dst=ui ComboBox '' 316 102 270 32
$src.DropDownStyle=$dst.DropDownStyle='DropDownList'
$languageType=[Windows.Globalization.Language,Windows.Globalization,ContentType=WindowsRuntime]
$langs=@($ocr::AvailableRecognizerLanguages)
# Offer common Windows OCR packs even on a clean installation.
foreach($tag in 'en-US','fr-FR','de-DE','es-ES','it-IT','ja-JP','ko-KR','zh-CN','ru-RU','pt-BR'){
 if($langs.LanguageTag -notcontains $tag){$langs+=$languageType::new($tag)}
}
function ensureOCR($language){
 if($ocr::IsLanguageSupported($language)){return}
 $tag=$language.LanguageTag
 if($tag -notmatch '^[a-z]{2}-[a-z]{2}$'){throw 'لغة غير مدعومة'}
 $status.Text='جارٍ تجهيز قراءة النصوص عبر Windows Update...'; $form.Refresh()
 $process=Start-Process -FilePath "$env:SystemRoot\System32\dism.exe" -Verb RunAs -ArgumentList "/Online /Add-Capability /CapabilityName:Language.OCR~~~$tag~0.0.1.0 /NoRestart" -Wait -PassThru
 if($process.ExitCode -eq 3010){throw 'يتطلب ويندوز إعادة التشغيل لإكمال التثبيت'}
 if($process.ExitCode -ne 0 -or !$ocr::IsLanguageSupported($language)){throw 'تعذر تجهيز اللغة. تحقق من Windows Update ثم أعد المحاولة'}
}
foreach($l in $langs){[void]$src.Items.Add($l.DisplayName)}
$targets=[ordered]@{'العربية'='ar';English='en';'Français'='fr';Deutsch='de';'Español'='es';Italiano='it';'Türkçe'='tr';'Русский'='ru';'中文'='zh-CN';'日本語'='ja';'한국어'='ko';'اردو'='ur';'हिन्दी'='hi';'فارسی'='fa';'Português'='pt'}
foreach($name in $targets.Keys){[void]$dst.Items.Add($name)}
$prefs="$env:LOCALAPPDATA\PCTranslate.languages"
$src.SelectedIndex=[array]::IndexOf([object[]]$langs.LanguageTag,'en-US'); $dst.SelectedIndex=0
if(Test-Path $prefs){
 $saved=Get-Content $prefs -Encoding UTF8
 if($src.Items.Contains($saved[0])){$src.SelectedItem=$saved[0]}
 if($dst.Items.Contains($saved[1])){$dst.SelectedItem=$saved[1]}
}
$go=ui Button 'ترجمة الشاشة    •    Ctrl + Alt + T' 24 150 562 47
$status=ui Label 'يُرسل النص فقط إلى ترجمة Google وليس الصورة' 24 209 562 50
$output=ui TextBox '' 24 262 562 278
$output.Multiline=$true; $output.Height=278; $output.ReadOnly=$true; $output.BackColor='White'; $output.ScrollBars='Vertical'
$copy=ui Button 'نسخ النص' 24 556 270 40
$copy.Add_Click({if($output.Text){[Windows.Forms.Clipboard]::SetText($output.Text)}})
$hide=ui Button 'إخفاء بجانب الساعة' 316 556 270 40
$hide.Add_Click({$form.Hide()})
$tray=New-Object Windows.Forms.NotifyIcon
$tray.Icon=[Drawing.SystemIcons]::Application; $tray.Text='PC Translate | Ctrl + Alt + T'; $tray.Visible=$true
$tray.Add_Click({$form.Show(); $form.WindowState='Normal'; $form.Activate()})
$timer=New-Object Windows.Forms.Timer
$timer.Interval=70
$version=[version]'1.0.1'
$update=ui Button "تحديث التطبيق  •  $version" 348 20 238 38
$update.Add_Click({
 $timer.Stop(); $update.Enabled=$false
 $temp=$null
 try{
  $status.Text='جارٍ البحث عن تحديثات على GitHub...'; $form.Refresh()
  [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
  $release=Invoke-RestMethod 'https://api.github.com/repos/qtada2010/PC-translet-/releases/latest' -TimeoutSec 20
  $latest=[version]$release.tag_name.TrimStart('v')
  if($latest -le $version){$status.Text='أنت تستخدم أحدث إصدار'; return}
  $asset=$release.assets | Where-Object name -eq 'PCTranslate-Setup.exe'
  $url=$asset.browser_download_url
  $digest=$asset.digest
  if(!$asset){
   $url="https://github.com/qtada2010/PC-translet-/raw/refs/tags/v$latest/PCTranslate-Setup.exe"
   if($release.body -notmatch 'sha256:[a-f0-9]{64}'){throw 'Missing checksum'}
   $digest=$Matches[0]
  }
  if($digest -notmatch '^sha256:[a-f0-9]{64}$'){throw 'Missing checksum'}
  $status.Text="جارٍ تنزيل الإصدار $latest ..."; $form.Refresh()
  $temp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString()+'.exe')
  Invoke-WebRequest $url -UseBasicParsing -OutFile $temp -TimeoutSec 90
  if(('sha256:'+(Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash) -ne $digest){throw 'Checksum mismatch'}
  $env:PCT_DOWNLOAD=$temp
  $worker=@'
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
try {
 for($i=0;$i -lt 50;$i++){
  Start-Sleep -Milliseconds 200
  try{[IO.File]::Replace($env:PCT_DOWNLOAD,$env:PCT_EXE,$env:PCT_DOWNLOAD+".bak"); [IO.File]::Delete($env:PCT_DOWNLOAD+".bak"); break}
  catch [IO.IOException]{if($i -eq 49){throw}}
 }
 Start-Process -FilePath $env:PCT_EXE
}catch{[void][Windows.Forms.MessageBox]::Show($_.Exception.Message,'PC Translate')}
'@
  $stage=Join-Path ([IO.Path]::GetDirectoryName($env:PCT_EXE)) ([guid]::NewGuid().ToString()+'.tmp')
  [IO.File]::Copy($temp,$stage)
  $env:PCT_DOWNLOAD=$stage
  $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($worker))
  Start-Process "$PSHOME\powershell.exe" -WindowStyle Hidden -ArgumentList "-NoProfile -EncodedCommand $encoded"
  $form.Close()
 }catch{$status.Text='تعذر التحديث. تحقق من الاتصال وصلاحية الكتابة في مجلد التطبيق'}
 finally{
  if($temp){Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue}
  if(!$form.IsDisposed){$timer.Start(); $update.Enabled=$true}
 }
})
function translateScreen {
 $timer.Stop(); $go.Enabled=$false
 try{
  ensureOCR $langs[$src.SelectedIndex]
  @($src.Text,$dst.Text) | Set-Content $prefs -Encoding UTF8
  $form.Hide(); Start-Sleep -Milliseconds 320
  $output.Clear(); $text=scan $langs[$src.SelectedIndex]
  if(!$text){throw 'لم يُكتشف نص. تحقق من لغة الشاشة'}
  $tl=$targets[$dst.Text]
  $output.RightToLeft=if($tl -in 'ar','ur','fa'){'Yes'}else{'No'}
  $status.Text='جارٍ الترجمة...'; $form.Show(); $form.Refresh()
  foreach($chunk in [regex]::Matches($text,'(?s).{1,550}(?=\s|$)|.{1,550}')){
   $q=[uri]::EscapeDataString($chunk.Value)
   $url="https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=$tl&dt=t&q=$q"
   $client=New-Object Net.WebClient; $client.Encoding=[Text.Encoding]::UTF8
   try{$json=$client.DownloadString($url) | ConvertFrom-Json}finally{$client.Dispose()}
   foreach($piece in $json[0]){$output.AppendText([string]$piece[0])}
  }
  $status.Text='تمت الترجمة • يُرسل النص فقط إلى Google'
 }catch{$status.Text=$_.Exception.Message}
 finally{$form.Show(); $form.WindowState='Normal'; $form.Activate(); $go.Enabled=$true; $timer.Start()}
}
$go.Add_Click({translateScreen})
$timer.Add_Tick({
 $pressed=[KeysAPI]::GetAsyncKeyState(17) -lt 0 -and [KeysAPI]::GetAsyncKeyState(18) -lt 0 -and [KeysAPI]::GetAsyncKeyState(84) -lt 0
 if($pressed -and !$script:down){$script:down=$true; translateScreen}
 $script:down=$pressed
})
$timer.Start()
if($env:PCT_TRAY -eq '1'){$form.Add_Shown({$form.Hide()})}
try{[Windows.Forms.Application]::Run($form)}finally{$tray.Dispose(); $timer.Dispose()}
