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
  $c.FlatAppearance.BorderSize=0; $c.Cursor='Hand'; $c.FlatStyle='Flat'; $c.BackColor='#175B66'; $c.ForeColor='White'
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
Add-Type -ReferencedAssemblies System.Windows.Forms,System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Windows.Forms;
public class RegionPicker : Form {
 Point anchor; bool moving; public Rectangle Area;
 public RegionPicker(Bitmap image,Rectangle screen){
  FormBorderStyle=FormBorderStyle.None; StartPosition=FormStartPosition.Manual;
  Bounds=screen; BackgroundImageLayout=ImageLayout.None; BackgroundImage=image;
  TopMost=true; DoubleBuffered=true; Cursor=Cursors.Cross; ShowInTaskbar=false;
 }
 protected override void OnMouseDown(MouseEventArgs e){
  if(e.Button!=MouseButtons.Left){DialogResult=DialogResult.Cancel;return;}
  anchor=e.Location; moving=Capture=true;
 }
 protected override void OnMouseMove(MouseEventArgs e){
  if(!moving)return;
  Area=Rectangle.Intersect(ClientRectangle,Rectangle.FromLTRB(Math.Min(anchor.X,e.X),Math.Min(anchor.Y,e.Y),Math.Max(anchor.X,e.X),Math.Max(anchor.Y,e.Y)));Invalidate();
 }
 protected override void OnMouseUp(MouseEventArgs e){
  if(!moving)return; OnMouseMove(e); moving=Capture=false;
  if(Area.Width>=5 && Area.Height>=5)DialogResult=DialogResult.OK;
 }
 protected override void OnKeyDown(KeyEventArgs e){if(e.KeyCode==Keys.Escape)DialogResult=DialogResult.Cancel;}
 protected override void OnPaint(PaintEventArgs e){
  Graphics g=e.Graphics; var state=g.Save(); g.ExcludeClip(Area);
  using(var shade=new SolidBrush(Color.FromArgb(105,0,0,15)))g.FillRectangle(shade,ClientRectangle);
  g.Restore(state); g.DrawRectangle(Pens.Aquamarine,Area);
 }
 public static void PaintWord(Graphics g,string text,float x,float y,float w,float h,bool rtl){
  if(w<1||h<1)return;
  RectangleF box=new RectangleF(x,y,w,h);
  using(var fmt=new StringFormat()){
   fmt.Alignment=fmt.LineAlignment=StringAlignment.Center;
   if(rtl)fmt.FormatFlags=StringFormatFlags.DirectionRightToLeft;
   g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
   float low=1, high=Math.Min(h,256);
   box.Inflate(-w*0.025f,-h*0.045f);
   for(int i=0;i<9;i++){
    float mid=(low+high)/2;
    using(var trial=new Font("Segoe UI",mid,GraphicsUnit.Pixel)){
     int chars,lines;
     SizeF size=g.MeasureString(text,trial,new SizeF(box.Width,100000f),fmt,out chars,out lines);
     if(chars==text.Length && size.Height<=box.Height*0.95f && size.Width<=box.Width)low=mid; else high=mid;
    }
   }
   using(var font=new Font("Segoe UI",low,GraphicsUnit.Pixel)){
    using(var bg=new SolidBrush(Color.FromArgb(17,30,48)))g.FillRectangle(bg,box);
    g.DrawString(text,font,Brushes.White,box,fmt);
   }
  }
 }
}
'@
function groupText($records){
 # Merge fragments on a shared baseline before sending the sentence to Google.
 $lines=New-Object Collections.ArrayList
 foreach($record in ($records | Sort-Object {$_.BoundingRect.Y})){
  $b=$record.BoundingRect
  if($record.Isolated){[void]$lines.Add($record); continue}
  $match=$null
  foreach($candidate in $lines){
   if($candidate.Isolated){continue}
   $a=$candidate.BoundingRect
   $height=[Math]::Min($a.Height,$b.Height)
   $overlap=[Math]::Min($a.Bottom,$b.Bottom)-[Math]::Max($a.Top,$b.Top)
   $gap=[Math]::Max($a.Left,$b.Left)-[Math]::Min($a.Right,$b.Right)
   if($overlap -ge 0.6*$height -and $gap -le 1.8*$height -and $gap -ge 0){$match=$candidate; break}
  }
  if(!$match){[void]$lines.Add($record); continue}
  $before=$b.Left -lt $a.Left
  if($sl -in 'ar','he','ur','fa'){$before=!$before}
  if($before){$match.Text=$record.Text+' '+$match.Text}else{$match.Text+=' '+$record.Text}
  $match.BoundingRect=[Drawing.RectangleF]::Union($a,$b)
 }
 # Join continued prose only when lines share a column and font size.
 $prev=$null
 foreach($line in $lines){
  $b=$line.BoundingRect
  if($prev){
   $a=$prev.BoundingRect
   $gap=$b.Top-$a.Bottom
   if(!$line.Isolated -and !$prev.Isolated -and $gap -ge -0.15*$b.Height -and $gap -le 1.15*$b.Height -and
      ([Math]::Abs($a.Left-$b.Left) -lt 1.3*$b.Height -or [Math]::Abs(($a.Left+$a.Right)-($b.Left+$b.Right)) -lt 1.5*$b.Height) -and $a.Width -ge 0.8*$b.Width -and
      $prev.Text.Length -ge 20 -and $prev.Text.Length+$line.Text.Length -lt 450 -and
      $prev.Text -notmatch '[.!?؟:。]$' -and $line.Text -notmatch '^[•–]'){
    $prev.Text+=' '+$line.Text
    $prev.BoundingRect=[Drawing.RectangleF]::Union($a,$b)
    continue
   }
   $prev
  }
  $prev=$line
 }
 if($prev){$prev}
}
function showOverlay($photo,$words,$sl,$tl){
 # Keep the translation on its own OCR record, never index by nullable text.
 if(!$words.Count){throw 'لم يُكتشف نص قابل للترجمة. حدّد مساحة أكبر وتحقق من لغة الشاشة'}
 $words=@(groupText $words)
 for($i=0;$i -lt $words.Count;){
  $batch=@(); $len=0
  while($i -lt $words.Count -and $batch.Count -lt 40 -and $len -lt 480){
   $batch+=$words[$i]; $len+=$words[$i].Text.Length+1; $i++
  }
  $status.Text="ترجمة أسطر الصورة  $i / $($words.Count)"; $status.Refresh()
  $reply=requestTranslation ($batch.Text -join "`n") $sl $tl
  $lines=@($reply.Trim() -split '\r?\n')
  for($j=0;$j -lt $batch.Count;$j++){
   $item=$batch[$j]
   if($lines.Count -eq $batch.Count -and $lines[$j].Trim()){$item.Translation=$lines[$j].Trim()}
   else{$item.Translation=requestTranslation $item.Text $sl $tl}
  }
 }
 # Render small selections at higher resolution instead of enlarging rasterized glyphs.
 $zoom=if($photo.Width*$photo.Height -le 500000){3}elseif($photo.Width*$photo.Height -le 2400000){2}else{1}
 $painted=[Drawing.Bitmap]::new(($photo.Width*$zoom),($photo.Height*$zoom))
 try{
  $canvas=[Drawing.Graphics]::FromImage($painted)
  try{
   $canvas.DrawImage($photo,0,0,$painted.Width,$painted.Height)
   foreach($word in $words){
    $value=$word.Translation
    $b=$word.BoundingRect
    [RegionPicker]::PaintWord($canvas,$value,($b.X*$zoom),($b.Y*$zoom),($b.Width*$zoom),($b.Height*$zoom),($tl -in 'ar','ur','fa','he'))
   }
  }finally{$canvas.Dispose()}
  $imagePanel.Image=$painted
  $preview.Enabled=$true
 }catch{$painted.Dispose(); throw}
}
function openImage($photo,$painted){
 $view=New-Object Windows.Forms.Form
 try{
  $view.Text='PC Translate   |   اضغط مطوّلًا لرؤية الأصل   •   انقر مرتين للحجم الحقيقي   •   Esc للإغلاق'
  $view.BackColor='#101725'; $view.WindowState='Maximized'; $view.AutoScroll=$true; $view.KeyPreview=$true
  $pic=New-Object Windows.Forms.PictureBox
  $pic.Dock='Fill'; $pic.SizeMode='Zoom'; $pic.Image=$painted
  $view.Controls.Add($pic)
  $pic.Add_MouseDown({$pic.Image=$photo}); $pic.Add_MouseUp({$pic.Image=$painted})
  $pic.Add_DoubleClick({
   if($pic.Dock -eq 'Fill'){$pic.Dock='None'; $pic.SizeMode='AutoSize'}else{$pic.SizeMode='Zoom'; $pic.Dock='Fill'}
  })
  $view.Add_KeyDown({if($_.KeyCode -eq 'Escape'){$view.Close()}})
  [void]$view.ShowDialog($form)
 }finally{$pic.Image=$null; $view.Dispose()}
}
function localizeNames([string]$text){
 # Avoid changing links, email addresses, paths and domain names.
 $pattern='(?i)(?<![\w@./-])Git\s*Hub(?![\w/-]|\.\w)'
 $text=[regex]::Replace($text,$pattern,'جيت هوب')
 return ($text -replace '(?<!\p{L})غيت\s*هب(?!\p{L})','جيت هوب')
}
function requestTranslation($chunk,$sl,$tl){
   if($tl -eq 'ar'){
    if($chunk -match '^\s*git\s*hub\s*$'){return 'جيت هوب'}
    if($sl -eq 'en'){
     # Normalize common idioms as complete phrases, not individual words.
     $chunk=$chunk -replace '\bgive it a shot\b','give it a try' -replace '\bended up enjoying\b','enjoyed' -replace '\bhow much fun ([^.!?\r\n]+?) had (last (?:year|week|month|summer))\b','how much $1 enjoyed it $2'
    }
   }
   $q=[uri]::EscapeDataString($chunk)
   $url="https://translate.googleapis.com/translate_a/single?client=gtx&sl=$sl&tl=$tl&dt=t&q=$q"
   $client=New-Object Net.WebClient; $client.Encoding=[Text.Encoding]::UTF8
   try{$json=$client.DownloadString($url) | ConvertFrom-Json}finally{$client.Dispose()}
   if(!$json -or !$json[0]){throw 'تعذر الحصول على الترجمة'}
   $reply=$(foreach($piece in $json[0]){if($piece){[string]$piece[0]}}) -join ''
   if([string]::IsNullOrWhiteSpace($reply)){throw 'لم تُرجع خدمة الترجمة نصًا'}
   if($tl -eq 'ar'){$reply=localizeNames $reply}
   return $reply
}
function scan($language,$tl){
 $engine=$ocr::TryCreateFromLanguage($language)
 $r=[Windows.Forms.SystemInformation]::VirtualScreen
 $img=New-Object Drawing.Bitmap($r.Width,$r.Height)
 $g=[Drawing.Graphics]::FromImage($img)
 try{
  $g.CopyFromScreen($r.Location,[Drawing.Point]::Empty,$r.Size)
  if($region.Checked){
   $picker=[RegionPicker]::new($img,$r)
   try{
    if($picker.ShowDialog() -ne 'OK'){throw 'تم إلغاء التحديد'}
    $crop=$img.Clone($picker.Area,$img.PixelFormat)
   }finally{$picker.BackgroundImage=$null; $picker.Dispose()}
   $g.Dispose(); $img.Dispose(); $img=$crop
  }
  $next=$img.Clone()
  $old=$imagePanel.Image
  $imagePanel.Image=$next; $hint.Visible=$false; $preview.Enabled=$false
  if($old -and $old -ne $script:photo){$old.Dispose()}
  if($script:photo){$script:photo.Dispose()}
  $script:photo=$next
  $script:words=@()
  $limit=[int]$ocr::MaxImageDimension
  $ratio=$limit / [double][Math]::Max($img.Width,$img.Height)
  $scale=[Math]::Min(2.0,$ratio)
  if($img.Height -lt 140 -or $img.Width -lt 480){$scale=[Math]::Min(3.0,$ratio)}
  foreach($invert in $false,$true){
   $script:words=@(readCapture $img $engine $scale $invert $tl)
   if($script:words.Count){break}
   $scale=[Math]::Min(1.5,$ratio)
  }
 }finally{
  $g.Dispose(); $img.Dispose()
 }
}
function readCapture($img,$engine,$scale,$invert,$tl){
 $w=[int]($img.Width*$scale); $h=[int]($img.Height*$scale)
 $inputImage=[Drawing.Bitmap]::new($w,$h)
 $mem=New-Object IO.MemoryStream
 $soft=$stream=$null
 try{
  $graphics=[Drawing.Graphics]::FromImage($inputImage)
  $attrs=[Drawing.Imaging.ImageAttributes]::new()
  try{
   if($invert){
    $matrix=[Drawing.Imaging.ColorMatrix]::new()
    $matrix.Matrix00=$matrix.Matrix11=$matrix.Matrix22=-1
    $matrix.Matrix40=$matrix.Matrix41=$matrix.Matrix42=1
    $attrs.SetColorMatrix($matrix)
   }
   $graphics.InterpolationMode='HighQualityBicubic'
   $graphics.DrawImage($img,[Drawing.Rectangle]::new(0,0,$w,$h),0,0,$img.Width,$img.Height,[Drawing.GraphicsUnit]::Pixel,$attrs)
  }finally{$graphics.Dispose(); $attrs.Dispose()}
  $inputImage.Save($mem,[Drawing.Imaging.ImageFormat]::Png); $mem.Position=0
  $stream=[IO.WindowsRuntimeStreamExtensions]::AsRandomAccessStream($mem)
  $d=waitResult ($decoder::CreateAsync($stream)) $decoder
  $soft=waitResult ($d.GetSoftwareBitmapAsync()) $bitmap
  $result=waitResult ($engine.RecognizeAsync($soft)) $resultType
  $plain=[string]$result.Text
  if($plain -notmatch '\p{L}'){return}
  # A Windows Runtime collection may expose Text but no usable word bounds.
  # Keep full sentences together and map scaled coordinates to the original.
  $arabic='[\u0620-\u064A\u066E-\u06D3\uFB50-\uFDFF\uFE70-\uFEFC]'
  $rows=@()
  try{
   foreach($line in $result.Lines){
    $sentence=([string]$line.Text).Trim()
    if($sentence -notmatch '\p{L}'){continue}
    if($tl -eq 'ar' -and $sentence -match $arabic){
     # Do not paint across existing Arabic, even in a mixed OCR line.
     foreach($token in $line.Words){
      $name=[string]$token.Text
      if($name -match $arabic -or $name -notmatch '[A-Za-z]'){continue}
      $r=$token.BoundingRect
      if(!$r.Width -or !$r.Height){continue}
      $box=[Drawing.RectangleF]::new($r.X/$scale,$r.Y/$scale,$r.Width/$scale,$r.Height/$scale)
      $rows+=[pscustomobject]@{Text=$name; BoundingRect=$box; Translation=''; Isolated=$true}
     }
     continue
    }
    $left=$w; $top=$h; $right=$bottom=0
    foreach($token in $line.Words){
     $r=$token.BoundingRect
     if(!$r.Width -or !$r.Height){continue}
     $left=[Math]::Min([double]$left,[double]$r.X)
     $top=[Math]::Min([double]$top,[double]$r.Y)
     $right=[Math]::Max([double]$right,[double]($r.X+$r.Width))
     $bottom=[Math]::Max([double]$bottom,[double]($r.Y+$r.Height))
    }
    if($right -le $left -or $bottom -le $top){$rows=@(); break}
    $box=[Drawing.RectangleF]::new($left/$scale,$top/$scale,($right-$left)/$scale,($bottom-$top)/$scale)
    $rows+=[pscustomobject]@{Text=$sentence; BoundingRect=$box; Translation=''}
   }
  }catch{$rows=@()}
  if($rows.Count){return $rows}
  if($tl -eq 'ar' -and $plain -match $arabic){return}
  $parts=@($plain -split '\r?\n' | Where-Object {$_ -match '\p{L}'})
  $height=$img.Height / $parts.Count
  for($n=0;$n -lt $parts.Count;$n++){
   $box=[Drawing.RectangleF]::new(0,$n*$height,$img.Width,$height)
   [pscustomobject]@{Text=$parts[$n]; BoundingRect=$box; Translation=''}
  }
 }finally{
  if($soft){$soft.Dispose()}; if($stream){$stream.Dispose()}
  $mem.Dispose(); $inputImage.Dispose()
 }
}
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
$form.BackColor='#101725'; $form.ForeColor='#E6EDF9'; $title.ForeColor='#66E0CB'
$form.ClientSize=New-Object Drawing.Size(850,652)
$form.AutoScroll=$true
$src.SetBounds(448,102,374,32); $dst.SetBounds(28,102,374,32)
$src.RightToLeft=$dst.RightToLeft='Yes'
$go=ui Button 'ترجمة الشاشة' 448 153 374 46
$go.BackColor='#64E3CB'; $go.ForeColor='#10232A'
$go.Font=New-Object Drawing.Font('Segoe UI',13,[Drawing.FontStyle]::Bold)
$mods=ui ComboBox '' 28 161 158 32
$key=ui ComboBox '' 196 161 86 32
$mods.DropDownStyle=$key.DropDownStyle='DropDownList'
$mods.Items.AddRange([object[]]@('Ctrl + Alt','Ctrl + Shift','Alt + Shift','Ctrl','Alt'))
foreach($k in @(65..90)+@(112..123)){
 [void]$key.Items.Add(([Windows.Forms.Keys]$k).ToString())
}
foreach($list in $mods,$key,$src,$dst){$list.BackColor="#202D43"; $list.ForeColor="White"; $list.FlatStyle="Flat"}
$mods.SelectedIndex=0; $key.SelectedItem='T'
$shortcutFile="$env:LOCALAPPDATA\PCTranslate.keys"
if(Test-Path $shortcutFile){
 $saved=@(Get-Content $shortcutFile)
 if($saved.Count -eq 2 -and $mods.Items.Contains($saved[0]) -and $key.Items.Contains($saved[1])){
  $mods.SelectedItem=$saved[0]; $key.SelectedItem=$saved[1]
 }
}
function applyShortcut {
 $script:vk=[int][Enum]::Parse([Windows.Forms.Keys],$key.Text)
 $tray.Text="PC Translate | $($mods.Text) + $($key.Text)"
}
$changed={
 applyShortcut
 @($mods.Text,$key.Text) | Set-Content $shortcutFile
 $status.Text="تم حفظ الاختصار: $($mods.Text) + $($key.Text)"
}
$mods.Add_SelectedIndexChanged($changed); $key.Add_SelectedIndexChanged($changed)
$imagePanel=New-Object Windows.Forms.PictureBox
$imagePanel.SetBounds(28,218,794,315)
$imagePanel.SizeMode='Zoom'; $imagePanel.BackColor='#192438'; $imagePanel.Cursor='Hand'
$form.Controls.Add($imagePanel)
$hint=ui Label 'التقط الشاشة أو حدّد منطقة لعرض الترجمة على الصورة هنا' 28 218 794 315
$hint.BackColor=$imagePanel.BackColor; $hint.TextAlign='MiddleCenter'; $hint.BringToFront()
foreach($label in @(@('لغة الشاشة',448,72,374),@('الترجمة إلى',28,72,374),@('اختصار الالتقاط',284,160,118))){
 $caption=ui Label $label[0] $label[1] $label[2] $label[3] 30
 $caption.TextAlign='MiddleRight'; $caption.ForeColor='#B8C9E4'
}
$region=ui CheckBox 'تحديد منطقة بالسحب' 596 548 226 38
$region.RightToLeft='Yes'
$preview=ui Button 'تكبير الصورة' 28 548 250 38
$preview.Enabled=$false
$preview.Add_Click({
 $timer.Stop()
 try{openImage $script:photo $imagePanel.Image}finally{$timer.Start()}
})
$imagePanel.Add_Click({$preview.PerformClick()})
$status=ui Label 'تُرسل النصوص فقط إلى ترجمة Google، وليس الصورة' 28 596 794 45
$status.TextAlign='TopRight'; $status.ForeColor='#9DCECA'
$tray=New-Object Windows.Forms.NotifyIcon
$tray.Icon=[Drawing.SystemIcons]::Application; $tray.Text='PC Translate | Ctrl + Alt + T'; $tray.Visible=$true
$menu=New-Object Windows.Forms.ContextMenuStrip
$restore=$menu.Items.Add('فتح المترجم')
$exitItem=$menu.Items.Add('خروج نهائي')
$tray.ContextMenuStrip=$menu
$restore.Add_Click({$form.Show(); $form.WindowState='Normal'; $form.Activate()})
$tray.Add_MouseClick({if($_.Button -eq 'Left'){$restore.PerformClick()}})
$exitItem.Add_Click({$script:quitting=$true; $form.Close()})
$form.Add_FormClosing({
 if(!$script:quitting -and $_.CloseReason -eq 'UserClosing'){
  $_.Cancel=$true; $form.Hide()
 }
})
$timer=New-Object Windows.Forms.Timer
$timer.Interval=45
$version=[version]'1.3.1'
$update=ui Button "تحديث التطبيق  •  $version" 614 20 208 38
applyShortcut
foreach($button in $preview,$update){$button.BackColor='#273954'}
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
  $script:quitting=$true; $form.Close()
 }catch{$status.Text='تعذر التحديث. تحقق من الاتصال وصلاحية الكتابة في مجلد التطبيق'}
 finally{
  if($temp){Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue}
  if(!$form.IsDisposed){$timer.Start(); $update.Enabled=$true}
 }
})
function translateScreen {
 $timer.Stop(); $go.Enabled=$false
 try{
  $language=$langs[$src.SelectedIndex]
  $sl=$language.LanguageTag.Split('-')[0]
  if($sl -eq 'zh'){$sl=if($language.LanguageTag -match 'TW|HK|Hant'){'zh-TW'}else{'zh-CN'}}
  @($src.Text,$dst.Text) | Set-Content $prefs -Encoding UTF8
  ensureOCR $language
  $form.Hide(); Start-Sleep -Milliseconds 320
  $targetName=[string]$dst.SelectedItem
  if(!$targetName){throw 'اختر لغة الترجمة'}
  $tl=$targets[$targetName]
  if(!$tl){throw 'لغة الترجمة غير متوفرة'}
  scan $language $tl
  $form.Show(); $form.WindowState='Normal'; $form.Refresh()
  showOverlay $script:photo $script:words $sl $tl
  openImage $script:photo $imagePanel.Image
  $status.Text='تمت الترجمة • يُرسل النص فقط إلى Google'
 }catch{$status.Text="L$($_.InvocationInfo.ScriptLineNumber): $($_.Exception.Message)"}
 finally{$form.Show(); $form.WindowState='Normal'; $form.Activate(); $go.Enabled=$true; $timer.Start()}
}
$go.Add_Click({translateScreen})

$timer.Add_Tick({
 $pressed=[KeysAPI]::GetAsyncKeyState($script:vk) -lt 0
 if($pressed){
  foreach($modifier in @{Ctrl=17;Alt=18;Shift=16}.GetEnumerator()){
   if(([KeysAPI]::GetAsyncKeyState($modifier.Value) -lt 0) -ne $mods.Text.Contains($modifier.Key)){$pressed=$false}
  }
 }
 if($pressed -and !$script:down){$script:down=$true; translateScreen}
 $script:down=$pressed
})
$timer.Start()
if($env:PCT_TRAY -eq '1'){$form.Add_Shown({$form.Hide()})}
try{[Windows.Forms.Application]::Run($form)}finally{if($imagePanel.Image -and $imagePanel.Image -ne $script:photo){$imagePanel.Image.Dispose()}; if($script:photo){$script:photo.Dispose()}; $tray.Dispose(); $menu.Dispose(); $timer.Dispose()}
