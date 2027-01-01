;;; BoToolCAD v1.6.1 (02.01.2027) - khung cua bo tool AutoCAD: thanh nut bam, bang tool, nut Cap nhat.
;;; Lenh: BT (bang nut bam), BTCAPNHAT (cap nhat). Moi tool la 1 file trong tools\ va tu ghi ten vao *bt-tools*.
(vl-load-com)

(setq *bt-goc* (strcat (getenv "APPDATA") "\\Autodesk\\ApplicationPlugins\\BoToolCAD.bundle"))
(setq *bt-repo* "nhohoanglux-prog/BoToolCAD")
;; ban tai ve bang GitHub Desktop (dung khi khong tai thang duoc)
(setq *bt-clone* (strcat (getenv "USERPROFILE") "\\Documents\\GitHub\\BoToolCAD\\BoToolCAD.bundle"))

(defun bt:win (p) (vl-string-translate "/" "\\" p))

;; doc file thanh danh sach dong khong rong
(defun bt:doc (path / f l ds)
  (if (setq f (open path "r"))
    (progn
      (while (setq l (read-line f))
        (setq l (vl-string-trim " \t\r" l))
        (if (/= l "") (setq ds (cons l ds))))
      (close f)))
  (reverse ds))

(defun bt:ver (/ ds)
  (setq ds (bt:doc (strcat *bt-goc* "\\Contents\\capnhat.txt")))
  (if ds (car ds) "?"))

(defun bt:so (v / l)
  (setq l (read (strcat "(" (vl-string-translate "." " " v) ")")))
  (if (and l (vl-every 'numberp l))
    (+ (* 10000 (car l)) (* 100 (cond ((cadr l)) (0))) (cond ((caddr l)) (0)))
    0))

(defun bt:mkdir (d / cha)
  (if (not (vl-file-directory-p d))
    (progn
      (setq cha (vl-filename-directory d))
      (if (and cha (/= cha d) (/= cha "")) (bt:mkdir cha))
      (vl-mkdir d)))
  (vl-file-directory-p d))

;; nap moi tool trong thu muc tools
(defun bt:nap (/ d f)
  (setq *bt-tools* nil d (strcat *bt-goc* "\\Contents\\tools\\"))
  (foreach f (acad_strlsort (cond ((vl-directory-files d "*.lsp" 1)) (T '())))
    (if (vl-catch-all-error-p (vl-catch-all-apply 'load (list (strcat d f))))
      (princ (strcat "\nKhong nap duoc " f)))))

;; ---- thanh nut bam ----
(defun bt:icon (cmd co / p)
  (setq p (strcat *bt-goc* "\\Contents\\icons\\" cmd "_" co ".bmp"))
  (if (findfile p) p (strcat *bt-goc* "\\Contents\\icons\\TOOL_" co ".bmp")))

(defun bt:nut (tb i cmd mota / b)
  (setq b (vla-AddToolbarButton tb i cmd mota (strcat (chr 3) (chr 3) cmd " ")))
  (vl-catch-all-apply 'vla-SetBitmaps (list b (bt:icon cmd "16") (bt:icon cmd "32"))))

(defun bt:thanh (lai / mg tbs cu tb i x)
  (setq mg (vla-item (vla-get-MenuGroups (vlax-get-acad-object)) 0)
        tbs (vla-get-Toolbars mg)
        cu (vl-catch-all-apply 'vla-item (list tbs "BoToolCAD")))
  ;; da co thanh dung so nut thi giu nguyen (giu cho ban da keo dan)
  (if (and (not lai) (not (vl-catch-all-error-p cu)) (= (vla-get-Count cu) (+ 2 (length *bt-tools*))))
    (vla-put-Visible cu :vlax-true)
    (bt:dung mg tbs cu)))

(defun bt:dung (mg tbs cu / tb i x)
  (if (not (vl-catch-all-error-p cu)) (vla-Delete cu))
  (setq tb (vla-Add tbs "BoToolCAD") i 0)
  (bt:nut tb i "BT" "Mo bang tool")
  (foreach x *bt-tools*
    (setq i (1+ i))
    (bt:nut tb i (car x) (cadr x)))
  (bt:nut tb (1+ i) "BTCAPNHAT" "Cap nhat BoToolCAD")
  (vla-put-Visible tb :vlax-true)
  (vl-catch-all-apply 'vla-Dock (list tb 2))) ; dinh mep trai de luon thay nut

;; ---- bang nut bam ----
(defun bt:dcl (/ path f i x)
  (setq path (strcat (getvar "TEMPPREFIX") "botoolcad.dcl"))
  (if (setq f (open path "w"))
    (progn
      (write-line (strcat "bt : dialog { label = \"BoToolCAD " (bt:ver) "\";") f)
      (setq i 0)
      (foreach x *bt-tools*
        (write-line (strcat ": button { key = \"t" (itoa i) "\"; label = \"" (car x) "  -  " (cadr x)
                            "\"; width = 60; height = 2; }") f)
        (setq i (1+ i)))
      (write-line ": button { key = \"cn\"; label = \"CAP NHAT BO TOOL\"; height = 2; }" f)
      (write-line ": button { key = \"cancel\"; label = \"Dong\"; is_cancel = true; }" f)
      (write-line "}" f)
      (close f)
      path)))

(defun c:BT ()
  (if c:BTTIENDO (c:BTTIENDO) (bt:bang-cu))
  (princ))

;; bang cu (hop thoai), dung khi thieu bang moi
(defun bt:bang-cu (/ path id i x r)
  (if (and (setq path (bt:dcl))
           (> (setq id (load_dialog path)) 0))
    (progn
      (if (new_dialog "bt" id)
        (progn
          (setq i 0)
          (foreach x *bt-tools*
            (action_tile (strcat "t" (itoa i)) (strcat "(done_dialog " (itoa (+ i 10)) ")"))
            (setq i (1+ i)))
          (action_tile "cn" "(done_dialog 2)")
          (setq r (start_dialog))))
      (unload_dialog id)
      (cond
        ((= r 2) (c:BTCAPNHAT))
        ((and r (>= r 10))
         (eval (read (strcat "(c:" (car (nth (- r 10) *bt-tools*)) ")"))))))
    (progn
      (princ "\nKhong mo duoc bang. Go thang ten lenh:")
      (foreach x *bt-tools* (princ (strcat "\n  " (car x) "  -  " (cadr x))))))
  (princ))

(defun c:BOTOOLCAD () (c:BT))

;; ---- cap nhat ----
;; tai 1 dia chi ve file; chi nhan ma 200
(defun bt:tai (url dich / req st ok)
  (setq ok
    (vl-catch-all-apply
      '(lambda ()
         (setq req (vlax-create-object "WinHttp.WinHttpRequest.5.1"))
         (vlax-invoke-method req 'Open "GET" url :vlax-false)
         (vlax-invoke-method req 'SetRequestHeader "User-Agent" "BoTool")
         (vlax-invoke-method req 'SetRequestHeader "Cache-Control" "no-cache")
         (vlax-invoke-method req 'Send)
         (if (= (vlax-get-property req 'Status) 200)
           (progn
             (setq st (vlax-create-object "ADODB.Stream"))
             (vlax-put-property st 'Type 1)
             (vlax-invoke st 'Open) ; vlax-invoke-method bao thieu tham so
             (vlax-invoke-method st 'Write (vlax-get-property req 'ResponseBody))
             (vlax-invoke-method st 'SaveToFile dich 2)
             (vlax-invoke-method st 'Close)
             T)))))
  (if st (vlax-release-object st))
  (if req (vlax-release-object req))
  (= ok T))

;; chi cho ghi file nam trong Contents\ hoac PackageContents.xml
(defun bt:hople (f)
  (and (not (vl-string-search ".." f))
       (not (vl-string-search ":" f))
       (not (vl-string-search "\\" f))
       (or (= f "PackageContents.xml") (wcmatch f "Contents/*"))))

;; lay 1 file tu nguon (web hoac thu muc clone) ve dich
(defun bt:lay (web f dich / src)
  (bt:mkdir (vl-filename-directory dich))
  (if (findfile dich) (vl-file-delete dich)) ; chi xoa file tam cua lan cap nhat truoc
  (if web
    (bt:tai (strcat web f) dich)
    (progn
      (setq src (strcat *bt-clone* "\\" (bt:win f)))
      (and (findfile src) (vl-file-copy src dich) T))))

;; chep file moi vao bo tool; file cu chuyen vao _to_delete (khong xoa)
(defun bt:thay (tam cu f / dich luu n)
  (setq dich (strcat *bt-goc* "\\" (bt:win f))
        luu (strcat *bt-goc* "\\_to_delete\\" cu "\\" (bt:win f))
        n 1)
  (bt:mkdir (vl-filename-directory dich))
  (if (findfile dich)
    (progn
      (bt:mkdir (vl-filename-directory luu))
      (while (findfile (strcat luu (if (> n 1) (itoa n) ""))) (setq n (1+ n)))
      (vl-file-rename dich (strcat luu (if (> n 1) (itoa n) "")))))
  (vl-file-copy (strcat tam (bt:win f)) dich))

(defun c:BTCAPNHAT (/ tam web mf ds moi cu files loi f)
  (setq tam (strcat (getvar "TEMPPREFIX") "botool_moi\\")
        web (strcat "https://raw.githubusercontent.com/" *bt-repo* "/main/BoToolCAD.bundle/")
        cu (bt:ver))
  (princ "\nDang kiem tra ban moi...")
  (bt:mkdir (strcat tam "Contents"))
  (setq mf (strcat tam "Contents\\capnhat.txt"))
  (if (not (bt:lay web "Contents/capnhat.txt" mf))
    (progn
      (setq web nil)
      (if (not (bt:lay nil "Contents/capnhat.txt" mf)) (setq mf nil))))
  (cond
    ((not mf)
     (alert (strcat "Chua tai duoc ban moi.\n\nKho GitHub dang rieng tu hoac may mat mang.\n"
                    "Neu dung GitHub Desktop: Clone kho BoToolCAD vao Documents\\GitHub, bam Pull, roi bam Cap nhat lai.")))
    (T
     (setq ds (bt:doc mf) moi (car ds))
     (foreach f (cdr ds)
       (if (wcmatch f "file *") (setq files (append files (list (substr f 6))))))
     (cond
       ((<= (bt:so moi) (bt:so cu))
        (alert (strcat "Dang la ban moi nhat: " cu
                       (if web "" "\n(Kiem theo thu muc GitHub Desktop: nho bam Pull truoc.)"))))
       ((not files) (alert "Danh sach cap nhat bi loi. Chua doi gi."))
       (T
        (foreach f files
          (if (not (and (bt:hople f) (bt:lay web f (strcat tam (bt:win f)))))
            (setq loi f)))
        (if loi
          (alert (strcat "Tai loi file " loi ". Chua doi gi, thu lai sau."))
          (progn
            ;; capnhat.txt chep sau cung: neu dut giua chung thi lan sau van cap nhat lai
            (foreach f files
              (if (and (/= f "Contents/capnhat.txt") (not (bt:thay tam cu f))) (setq loi f)))
            (if (not loi) (bt:thay tam cu "Contents/capnhat.txt"))
            (if loi
              (alert (strcat "Khong ghi duoc " loi ". Dong AutoCAD roi chay lai CaiDat.bat."))
              (progn
                (load (strcat *bt-goc* "\\Contents\\BoToolCAD.lsp"))
                (bt:khoidong T)
                (alert (strcat "Da cap nhat " cu " -> " moi
                               "\nBan ve dang mo khac: dong mo lai de dung ban moi."))))))))))
  (princ))

;; nap tool; thanh nut chi dung lai 1 lan moi phien AutoCAD (hoac khi vua cap nhat)
(defun bt:khoidong (lai)
  (bt:nap)
  (if (or lai (not (vl-bb-ref 'bt-thanh)))
    (if (vl-catch-all-error-p (vl-catch-all-apply 'bt:thanh (list lai)))
      (princ "\nKhong tao duoc thanh nut, go BT de mo bang.")
      (vl-bb-set 'bt-thanh T))))

(bt:khoidong nil)
(princ "\nBoToolCAD da nap. Bam nut tren thanh BoToolCAD hoac go BT.")
(princ)
