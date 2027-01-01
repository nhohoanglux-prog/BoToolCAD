;;; VniUni.lsp v1.0 (01.01.2027) - Doi chu VNI (loi font "PHOONG NGUU") sang Unicode + font Arial.
;;; Lenh: VNIUNI -> doi toan bo chu trong ban ve dang mo (ca trong block). U de hoan tac.
;;; Truoc khi doi, tu chep file .dwg dang luu thanh <ten>_truoc_VNIUNI.dwg (khong ghi de ban chep cu).
;;; Chuoi da la Unicode (co ky tu ngoai 255) duoc giu nguyen. Chua doi chu trong Table.
;;; Sinh bang boi tools/test_vniuni.py; kiem: python3 test_vniuni.py
(vl-load-com)

(if (not (assoc "VNIUNI" *bt-tools*))
  (setq *bt-tools* (append *bt-tools* '(("VNIUNI" "Sua chu VNI loi font -> Unicode")))))

(setq *vu-pairs* '(
    ((65 192) . 7846) ((65 193) . 7844) ((65 194) . 194) ((65 195) . 7850) ((65 196) . 7852) ((65 197) . 7848)
    ((65 200) . 7856) ((65 201) . 7854) ((65 202) . 258) ((65 203) . 7862) ((65 207) . 7840) ((65 213) . 195)
    ((65 216) . 192) ((65 217) . 193) ((65 218) . 7858) ((65 219) . 7842) ((65 220) . 7860) ((65 224) . 7846)
    ((65 225) . 7844) ((65 226) . 194) ((65 227) . 7850) ((65 228) . 7852) ((65 229) . 7848) ((65 232) . 7856)
    ((65 233) . 7854) ((65 234) . 258) ((65 235) . 7862) ((65 239) . 7840) ((65 245) . 195) ((65 248) . 192)
    ((65 249) . 193) ((65 250) . 7858) ((65 251) . 7842) ((65 252) . 7860) ((69 192) . 7872) ((69 193) . 7870)
    ((69 194) . 202) ((69 195) . 7876) ((69 196) . 7878) ((69 197) . 7874) ((69 207) . 7864) ((69 213) . 7868)
    ((69 216) . 200) ((69 217) . 201) ((69 219) . 7866) ((69 224) . 7872) ((69 225) . 7870) ((69 226) . 202)
    ((69 227) . 7876) ((69 228) . 7878) ((69 229) . 7874) ((69 239) . 7864) ((69 245) . 7868) ((69 248) . 200)
    ((69 249) . 201) ((69 251) . 7866) ((79 192) . 7890) ((79 193) . 7888) ((79 194) . 212) ((79 195) . 7894)
    ((79 196) . 7896) ((79 197) . 7892) ((79 207) . 7884) ((79 213) . 213) ((79 216) . 210) ((79 217) . 211)
    ((79 219) . 7886) ((79 224) . 7890) ((79 225) . 7888) ((79 226) . 212) ((79 227) . 7894) ((79 228) . 7896)
    ((79 229) . 7892) ((79 239) . 7884) ((79 245) . 213) ((79 248) . 210) ((79 249) . 211) ((79 251) . 7886)
    ((85 207) . 7908) ((85 213) . 360) ((85 216) . 217) ((85 217) . 218) ((85 219) . 7910) ((85 239) . 7908)
    ((85 245) . 360) ((85 248) . 217) ((85 249) . 218) ((85 251) . 7910) ((89 213) . 7928) ((89 216) . 7922)
    ((89 217) . 221) ((89 219) . 7926) ((89 245) . 7928) ((89 248) . 7922) ((89 249) . 221) ((89 251) . 7926)
    ((97 224) . 7847) ((97 225) . 7845) ((97 226) . 226) ((97 227) . 7851) ((97 228) . 7853) ((97 229) . 7849)
    ((97 232) . 7857) ((97 233) . 7855) ((97 234) . 259) ((97 235) . 7863) ((97 239) . 7841) ((97 245) . 227)
    ((97 248) . 224) ((97 249) . 225) ((97 250) . 7859) ((97 251) . 7843) ((97 252) . 7861) ((101 224) . 7873)
    ((101 225) . 7871) ((101 226) . 234) ((101 227) . 7877) ((101 228) . 7879) ((101 229) . 7875) ((101 239) . 7865)
    ((101 245) . 7869) ((101 248) . 232) ((101 249) . 233) ((101 251) . 7867) ((111 224) . 7891) ((111 225) . 7889)
    ((111 226) . 244) ((111 227) . 7895) ((111 228) . 7897) ((111 229) . 7893) ((111 239) . 7885) ((111 245) . 245)
    ((111 248) . 242) ((111 249) . 243) ((111 251) . 7887) ((117 239) . 7909) ((117 245) . 361) ((117 248) . 249)
    ((117 249) . 250) ((117 251) . 7911) ((121 245) . 7929) ((121 248) . 7923) ((121 249) . 253) ((121 251) . 7927)
    ((212 207) . 7906) ((212 213) . 7904) ((212 216) . 7900) ((212 217) . 7898) ((212 219) . 7902) ((212 239) . 7906)
    ((212 245) . 7904) ((212 248) . 7900) ((212 249) . 7898) ((212 251) . 7902) ((214 207) . 7920) ((214 213) . 7918)
    ((214 216) . 7914) ((214 217) . 7912) ((214 219) . 7916) ((214 239) . 7920) ((214 245) . 7918) ((214 248) . 7914)
    ((214 249) . 7912) ((214 251) . 7916) ((244 239) . 7907) ((244 245) . 7905) ((244 248) . 7901) ((244 249) . 7899)
    ((244 251) . 7903) ((246 239) . 7921) ((246 245) . 7919) ((246 248) . 7915) ((246 249) . 7913) ((246 251) . 7917)))
(setq *vu-single* '(
    (198 . 7880) (206 . 7924) (209 . 272) (210 . 7882) (211 . 296) (212 . 416)
    (214 . 431) (230 . 7881) (238 . 7925) (241 . 273) (242 . 7883) (243 . 297)
    (244 . 417) (246 . 432)))
(setq *vu-weak* '(
    (79 192) (79 193) (79 195) (79 200) (79 201) (79 202)
    (79 224) (79 225) (79 227) (79 232) (79 233) (79 234)
    (85 192) (85 193) (85 194) (85 195) (85 200) (85 201)
    (85 202) (85 224) (85 225) (85 226) (85 227) (85 232)
    (85 233) (85 234) (111 224) (117 224)))
(setq *vu-strong1* '(198 209 214 230 241 246))

;; ma -> "\U+XXXX" (AutoCAD tu hien dung chu)
(defun vu:u (n / h s)
  (setq h "0123456789ABCDEF" s "")
  (repeat 4 (setq s (strcat (substr h (1+ (rem n 16)) 1) s) n (/ n 16)))
  (strcat "\\U+" s))

;; tra ve (chuoi-moi dau-hieu-manh) hoac nil neu khong co gi de doi
(defun vu:doi (s vni / i n a b p out manh doi uni)
  (setq i 1 n (strlen s) out "")
  (while (<= i n)
    (if (> (ascii (substr s i 1)) 255) (setq uni T))
    (setq i (1+ i)))
  (setq i 1)
  (while (and (not uni) (<= i n))
    (setq a (ascii (substr s i 1))
          b (if (< i n) (ascii (substr s (1+ i) 1)) 0)
          p (assoc (list a b) *vu-pairs*))
    (cond
      (p (if (not (member (list a b) *vu-weak*)) (setq manh T))
         (setq out (strcat out (vu:u (cdr p))) i (+ i 2) doi T))
      ((setq p (assoc a *vu-single*))
         (if (member a *vu-strong1*) (setq manh T))
         (setq out (strcat out (vu:u (cdr p))) i (1+ i) doi T))
      (T (setq out (strcat out (substr s i 1)) i (1+ i)))))
  (if (and doi (not uni) (or manh vni)) out))

;; font ghi trong MTEXT: \fVNI-xxx| -> \fArial|
(defun vu:mfont (s / p q k)
  (setq k 0)
  (while (and (< k 50) (setq p (vl-string-search "\\FVNI" (strcase s))))
    (setq q (+ p 2) k (1+ k))
    (while (and (< q (strlen s)) (not (member (substr s (1+ q) 1) '("|" ";")))) (setq q (1+ q)))
    (setq s (strcat (substr s 1 (+ p 2)) "Arial" (substr s (1+ q)))))
  s)

;; ten text style (dim co TextStyle rieng, StyleName cua dim la dim style)
(defun vu:st (obj)
  (cond ((vlax-property-available-p obj 'TextStyle) (vla-get-TextStyle obj))
        ((vlax-property-available-p obj 'TextStyleName) (vla-get-TextStyleName obj))
        ((vlax-property-available-p obj 'StyleName) (vla-get-StyleName obj))))

(defun vu:stylevni (doc obj / n st)
  (and (setq n (vl-catch-all-apply 'vu:st (list obj)))
       (= (type n) 'STR)
       (not (vl-catch-all-error-p
              (setq st (vl-catch-all-apply 'vla-item (list (vla-get-TextStyles doc) n)))))
       (wcmatch (strcase (vla-get-FontFile st)) "*VNI*")))

;; doi mot thuoc tinh chu cua mot doi tuong
(defun vu:sua (doc obj prop / s moi r)
  (setq s (vlax-get-property obj prop)
        moi (vu:doi s (vu:stylevni doc obj)))
  (if moi
    (progn
      (setq r (vl-catch-all-apply 'vlax-put-property (list obj prop (vu:mfont moi))))
      (if (vl-catch-all-error-p r)
        (setq *vu-loi* (1+ *vu-loi*))
        (progn
          (setq *vu-n* (1+ *vu-n*))
          (setq r (vl-catch-all-apply 'vu:st (list obj)))
          (if (and r (= (type r) 'STR) (not (member r *vu-styles*)))
            (setq *vu-styles* (cons r *vu-styles*))))))))

(defun vu:obj (doc obj / ten)
  (setq ten (vla-get-ObjectName obj))
  (cond
    ((wcmatch ten "AcDbText,AcDbMText,AcDbAttributeDefinition,AcDbMLeader")
     (if (vlax-property-available-p obj 'TextString) (vu:sua doc obj 'TextString)))
    ((wcmatch ten "*Dimension") (vu:sua doc obj 'TextOverride))
    ((and (= ten "AcDbBlockReference") (= (vla-get-HasAttributes obj) :vlax-true))
     (foreach at (vlax-invoke obj 'GetAttributes) (vu:sua doc at 'TextString)))))

(defun c:VNIUNI (/ *error* doc f)
  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object)))
  (defun *error* (msg)
    (vla-EndUndoMark doc)
    (princ (strcat "\nLoi: " msg))
    (princ))
  (if (= (getvar "DWGTITLED") 1)
    (progn
      (setq f (strcat (getvar "DWGPREFIX") (vl-filename-base (getvar "DWGNAME")) "_truoc_VNIUNI.dwg"))
      (if (vl-file-copy (strcat (getvar "DWGPREFIX") (getvar "DWGNAME")) f)
        (princ (strcat "\nDa chep ban goc: " f)))))
  (setq *vu-n* 0 *vu-loi* 0 *vu-styles* nil)
  (vla-StartUndoMark doc)
  (vlax-for blk (vla-get-Blocks doc)
    (if (= (vla-get-IsXRef blk) :vlax-false)
      (vlax-for obj blk (vu:obj doc obj))))
  (foreach ten *vu-styles*
    (vl-catch-all-apply
      '(lambda () (vla-SetFont (vla-item (vla-get-TextStyles doc) ten) "Arial" :vlax-false :vlax-false 0 34))))
  (vla-Regen doc 1)
  (vla-EndUndoMark doc)
  (princ (strcat "\nDa doi " (itoa *vu-n*) " chu."
                 (if (> *vu-loi* 0) (strcat " Khong doi duoc " (itoa *vu-loi*) " (layer khoa?).") "")
                 " Go U de hoan tac; kiem tra roi moi luu."))
  (princ))

(princ "\nDa nap VniUni. Go VNIUNI de sua chu VNI loi font.")
(princ)
