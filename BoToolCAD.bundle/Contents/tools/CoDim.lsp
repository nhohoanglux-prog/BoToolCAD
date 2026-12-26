;;; CoDim.lsp v1.0 (26.12.2026) - Doi co dim da ve, KHONG doi so do, khong phai dim lai.
;;; Lenh: CODIM -> nhap chieu cao chu muon co (hoac go M de lay theo dim mau) -> quet dim -> Enter de thoat.
;;; Cach lam: dat ty le tong (Dim scale overall) rieng cho tung dim, nen chu + mui ten + chan dim to nho cung nhau.
;;; Chu tieng Viet viet khong dau de AutoCAD doi cu khong bi loi font.
(vl-load-com)

;; ghi ten vao bang BoToolCAD (lenh BT); nap rieng file nay van chay binh thuong
(if (not (assoc "CODIM" *bt-tools*))
  (setq *bt-tools* (append *bt-tools* '(("CODIM" "Doi co dim da ve (khong phai dim lai)")))))

(defun codim:style (doc obj)
  (vla-item (vla-get-TextStyles doc) (vla-get-TextStyle obj)))

;; chieu cao chu that dang hien cua mot dim
(defun codim:cao (doc obj / h s)
  (setq h (vla-get-Height (codim:style doc obj))
        s (vla-get-ScaleFactor obj))
  (if (> h 0) h (* (vla-get-TextHeight obj) (if (> s 0) s 1.0))))

;; dim annotative: bo qua, vi co chu di theo annotation scale
(defun codim:anno (e / x nums)
  (setq x (assoc -3 (entget e '("AcadAnnotative"))))
  (if x
    (progn
      (setq nums (vl-remove-if-not '(lambda (p) (= (car p) 1070)) (cdr (cadr x))))
      (and nums (= (cdr (last nums)) 1)))))

;; text style co chieu cao co dinh thi ty le khong an -> tao ban sao cao 0 (cung font)
(defun codim:style0 (doc obj / st new tf b i cs pf)
  (setq st (codim:style doc obj))
  (if (> (vla-get-Height st) 0)
    (progn
      (setq new (vla-Add (vla-get-TextStyles doc) (strcat (vla-get-Name st) "_CODIM")))
      (vla-GetFont st 'tf 'b 'i 'cs 'pf)
      (if (= tf "")
        (progn
          (vla-put-FontFile new (vla-get-FontFile st))
          (vl-catch-all-apply 'vla-put-BigFontFile (list new (vla-get-BigFontFile st))))
        (vla-SetFont new tf b i cs pf))
      (vla-put-Width new (vla-get-Width st))
      (vla-put-ObliqueAngle new (vla-get-ObliqueAngle st))
      (vla-put-Height new 0.0)
      (vla-put-TextStyle obj (vla-get-Name new)))))

(defun codim:doi (doc obj h)
  (codim:style0 doc obj)
  (vla-put-ScaleFactor obj (/ h (vla-get-TextHeight obj)))
  (vla-Update obj))

(defun c:CODIM (/ *error* doc h r e ss i n loi anno en obj)
  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object)))
  (defun *error* (msg)
    (vla-EndUndoMark doc)
    (if (not (member msg '("Function cancelled" "quit / exit abort")))
      (princ (strcat "\nLoi: " msg)))
    (princ))
  (if (not *codim-h*)
    (setq *codim-h* (* (getvar "DIMTXT") (if (> (getvar "DIMSCALE") 0) (getvar "DIMSCALE") 1.0))))
  (initget 6 "Mau")
  (setq r (getdist (strcat "\nChieu cao chu dim muon co [Mau] <" (rtos *codim-h* 2 2) ">: ")))
  (cond
    ((= r "Mau")
     (setq e (car (entsel "\nChon mot dim dang dung co: ")))
     (if (and e (wcmatch (cdr (assoc 0 (entget e))) "*DIMENSION"))
       (setq h (codim:cao doc (vlax-ename->vla-object e)))
       (princ "\nDo khong phai dim.")))
    (r (setq h r))
    (T (setq h *codim-h*)))
  (if h
    (progn
      (setq *codim-h* h)
      (princ (strcat "\nCo chu = " (rtos h 2 2) ". Quet dim can doi, Enter de thoat."))
      (while (setq ss (ssget "_:L" '((0 . "*DIMENSION"))))
        (setq i 0 n 0 loi 0 anno 0)
        (vla-StartUndoMark doc)
        (repeat (sslength ss)
          (setq en (ssname ss i)
                obj (vlax-ename->vla-object en)
                i (1+ i))
          (cond
            ((codim:anno en) (setq anno (1+ anno)))
            ((vl-catch-all-error-p (vl-catch-all-apply 'codim:doi (list doc obj h)))
             (setq loi (1+ loi)))
            (T (setq n (1+ n)))))
        (vla-EndUndoMark doc)
        (princ (strcat "\nDa doi " (itoa n) " dim."
                       (if (> anno 0) (strcat " Bo qua " (itoa anno) " dim annotative.") "")
                       (if (> loi 0) (strcat " Khong doi duoc " (itoa loi) " dim.") ""))))))
  (princ))

(princ "\nDa nap CoDim. Go CODIM de doi co dim.")
(princ)
