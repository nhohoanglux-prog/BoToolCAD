;;; BoToolCAD v1.1.0 (01.01.2027) - khung cua bo tool AutoCAD.
;;; Lenh: BT (hoac BOTOOLCAD) mo bang tool. Moi tool nam trong thu muc tools va tu ghi ten vao *bt-tools*.
(vl-load-com)

(defun bt:dong (x) (strcat (car x) "   -   " (cadr x)))

;; tao file giao dien bang trong thu muc tam (ghi de moi lan), tra ve duong dan
(defun bt:dcl (/ path f)
  (setq path (strcat (getvar "TEMPPREFIX") "botoolcad.dcl")
        f (open path "w"))
  (if f
    (progn
      (foreach line
        '("bt : dialog { label = \"BoToolCAD 1.1.0\";"
          "  : list_box { key = \"ds\"; label = \"Chon tool roi bam OK (hoac bam dup)\"; width = 60; height = 14; allow_accept = true; }"
          "  ok_cancel;"
          "}")
        (write-line line f))
      (close f)
      path)))

(defun c:BT (/ path id chon ok)
  (cond
    ((not *bt-tools*) (princ "\nChua co tool nao duoc nap."))
    ((and (setq path (bt:dcl))
          (> (setq id (load_dialog path)) 0))
     (if (new_dialog "bt" id)
       (progn
         (start_list "ds")
         (foreach x *bt-tools* (add_list (bt:dong x)))
         (end_list)
         (setq chon "0")
         (set_tile "ds" chon)
         (action_tile "ds" "(setq chon $value)")
         (action_tile "accept" "(done_dialog 1)")
         (action_tile "cancel" "(done_dialog 0)")
         (setq ok (start_dialog))))
     (unload_dialog id)
     (if (= ok 1)
       (eval (read (strcat "(c:" (car (nth (atoi chon) *bt-tools*)) ")")))))
    (T
     (princ "\nKhong mo duoc bang. Go thang ten lenh:")
     (foreach x *bt-tools* (princ (strcat "\n  " (bt:dong x))))))
  (princ))

(defun c:BOTOOLCAD () (c:BT))

(princ "\nBoToolCAD da nap. Go BT de mo bang tool.")
(princ)
