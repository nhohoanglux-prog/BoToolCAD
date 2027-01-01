;;; TienDo.lsp v1.0 - Bang tien do viec Claude dang lam, bam mep trai cua so AutoCAD.
;;; Lenh: BTTIENDO (mo lai bang). Tu mo 1 lan moi phien AutoCAD. Khong dung vao ban ve.
;;; Bang la cua so rieng (tiendo\bang.ps1), doc thu muc _bang-tien-do\viec tren may.
(vl-load-com)

(if (not (assoc "BTTIENDO" *bt-tools*))
  (setq *bt-tools* (append *bt-tools* '(("BTTIENDO" "Bang tien do viec Claude dang lam")))))

(defun c:BTTIENDO (/ ps hwnd sh)
  (setq ps (strcat (getenv "APPDATA") "\\Autodesk\\ApplicationPlugins\\BoToolCAD.bundle\\Contents\\tiendo\\bang.ps1")
        hwnd (vl-catch-all-apply 'vlax-get-property (list (vlax-get-acad-object) 'HWND)))
  (if (= (type hwnd) 'VARIANT) (setq hwnd (vlax-variant-value hwnd)))
  (if (not (numberp hwnd)) (setq hwnd 0))
  (if (findfile ps)
    (progn
      (setq sh (vlax-create-object "WScript.Shell"))
      (vlax-invoke-method sh 'Run
        (strcat "powershell.exe -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File \""
                ps "\" -Cua " (itoa (fix hwnd)))
        0 :vlax-false)
      (vlax-release-object sh))
    (princ "\nKhong thay bang.ps1, bam Cap nhat lai."))
  (princ))

;; tu mo khi AutoCAD vua bat
(if (not (vl-bb-ref 'bt-tiendo))
  (progn (vl-bb-set 'bt-tiendo T) (vl-catch-all-apply 'c:BTTIENDO)))
