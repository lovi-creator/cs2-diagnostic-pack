# CS2 診斷包

這個工具是給朋友在 Windows 電腦上手動執行的 CS2（Counter-Strike 2，遊戲）診斷工具。它不會安裝遠端控制、不會常駐背景、不會修改遊戲或系統設定。

目前版本：`0.1.0`

## 怎麼用

1. 把整個 `cs2-diagnostic-pack` 資料夾傳給朋友。
2. 朋友解壓縮後，雙擊 `Run-CS2-Diagnostics.bat`。
3. 視窗問 `Continue? Type Y to continue` 時，輸入 `Y`。
4. 等它跑完，桌面會出現 `CS2_Diagnostic_Report_日期時間.zip`。
5. 請朋友把那個 ZIP（壓縮檔）傳給你，你再丟給我分析。

如果 Windows 擋住 `.bat`，可以右鍵 `Run-CS2-Diagnostics.bat`，選「以系統管理員身分執行」。管理員權限不是必要，但有時候可以讀到比較完整的 Event Viewer（事件檢視器）紀錄。

## 它會收集什麼

- Windows 版本、CPU（處理器）、RAM（記憶體）、硬碟剩餘空間
- GPU driver（顯示卡驅動）版本
- DirectX（遊戲圖形元件）診斷資料
- CS2 / Steam（遊戲平台）安裝位置與遊戲檔案資訊
- Event Viewer（事件檢視器）裡最近 14 天的遊戲崩潰、顯示卡錯誤、硬體錯誤
- Windows Error Reporting（Windows 錯誤回報）裡跟 CS2 / Steam 相關的崩潰報告
- 可能衝突的 overlay（遊戲浮層）或背景程式，例如 Discord、NVIDIA overlay、MSI Afterburner、RivaTuner

## 它不會收集什麼

- 不會收集密碼
- 不會收集瀏覽器 cookie（登入憑證）
- 不會收集瀏覽紀錄
- 不會截圖
- 不會複製私人文件
- 不會複製 crash dump（崩潰記憶體檔），只會列出檔名與時間

注意：Windows crash report（崩潰報告）可能會包含本機檔案路徑與 Windows 使用者名稱。如果朋友很在意隱私，可以先把 ZIP 傳給你，你再決定要不要轉給我看。

## 開源與維護

這個專案適合公開維護，因為使用者可以直接檢查腳本做了什麼事。後續維護重點會放在：

- 更清楚的 privacy（隱私）邊界
- 更準確的 CS2 / Steam / GPU driver（顯示卡驅動）診斷
- 更簡單的非技術使用者操作流程
- 更安全的遠端協助流程，不引導使用者安裝不明控制工具

授權：MIT License（開源授權）

## 如果你真的要遠端協助

不要用不明的完整控制程式。建議用 Windows Quick Assist（快速協助）、Chrome Remote Desktop（Chrome 遠端桌面）、AnyDesk 或 RustDesk 這類會顯示畫面、需要朋友同意、可以隨時中止的工具。

我這邊不能自己直接連到你朋友的電腦。實際做法是你或朋友開遠端桌面（remote desktop，遠端操作畫面），你把畫面、錯誤訊息、或這個診斷 ZIP 提供給我，我再一步步幫你判斷要怎麼修。
