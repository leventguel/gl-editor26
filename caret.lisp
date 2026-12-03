(defstruct caret-stop
  key
  fragment
  local-offset
  x
  y)

;; Pseudocode to integrate into your existing move-right:
(cond
  ((and boundary-at-current-column
        (not (eq boundary-affinity :boundary)))
   (setf boundary-affinity :boundary))

  (t
   (setf boundary-affinity :normal)
   ;; Run your existing move-right logic.
   ))


(cond
  ;; First movement reaches the boundary stop.
  ((and boundary-at-current-column
        (not (eq (editor-cursor-boundary-affinity editor)
                 :boundary)))
   (setf (editor-cursor-boundary editor) boundary-at-current-column
         (editor-cursor-boundary-affinity editor) :boundary))

  ;; A later movement can leave the boundary.
  (t
   (setf (editor-cursor-boundary editor) nil
         (editor-cursor-boundary-affinity editor) :normal)
   ;; Continue with the appropriate movement logic.
   ...))
