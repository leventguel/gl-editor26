(defpackage :gl-editor.clipboard.clipboard
  (:use :cl)
  (:import-from :split-sequence
                :split-sequence)
  (:import-from :gl-editor.core.geometry
                :logical-pos
                :logical-pos-line
                :logical-pos-col
                :visual-pos
                :visual-pos-row
                :visual-pos-col
                :selection-geometry
                :selection-geometry-mode-kind
                :selection-geometry-logical-start
                :selection-geometry-logical-end
                :selection-geometry-visual-start
                :selection-geometry-visual-end
                :selection-geometry-logical-lines
                :selection-geometry-visual-lines
                :selection-geometry-width
                :selection-geometry-height
                :selection-geometry-per-line-ranges)
    (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-line
                :buffer-line-count
                :buffer-replace-line
                :buffer-insert-line
                :buffer-delete-line
                :buffer-copy-lines
                :buffer-set-lines)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-selection-active-p
                :editor-selection-start-x
                :editor-selection-start-y
                :editor-selection-end-x
                :editor-selection-end-y
                :editor-selection-start-vx
                :editor-selection-start-vy
                :editor-selection-end-vx
                :editor-selection-end-vy
                :editor-buffer
                :editor-cursor-x
                :editor-cursor-y
                :editor-selection-mode
                :editor-cursor-mode
                :editor-cursor-geom
                :editor-cursor-mutation
                :editor-vertical-col
                :editor-vertical-start-line
                :editor-vertical-end-line
                :editor-clipboard
                :editor-undo-stack
                :editor-redo-stack
                :editor-global-mode
                :set-editor-clipboard
                :insert-char-at
                :replace-char-at
                :snapshot-editor-state
                :editor-canonical-selection)
  (:import-from :gl-editor.core.state-dependents.visual-lines
                :visual->logical
                :logical->visual)
  (:import-from :gl-editor.core.state-dependents.cursor-state
                :sync-cursor-state)
  (:import-from :gl-editor.core.state-dependents.patch-pasting
                :paste-patch
                :paste-patch-mode
                :paste-patch-geometry
                :paste-patch-text-data
                :paste-patch-inverse-text-data
                :record-paste-patch)
  (:import-from :gl-editor.canonical.canonical
                :canonical-selection
                :canonical-selection-active-p
                :canonical-selection-logical-start
                :canonical-selection-logical-end)
  (:import-from :gl-editor.selection.selection
                :sync-editor->canonical
                :sync-canonical->editor
                :selection-active-p)
  (:import-from :gl-editor.selection.selection-geometry
                :extract-selection-geometry)
  (:import-from :gl-editor.selection.selection-geometry-canonical
                :extract-selection-geometry-canonical)
  (:import-from :gl-editor.selection.selection-controller
                :extract-selection
                :delete-selection
		:collapse-selection)
  (:import-from :gl-editor.clipboard.clipboard-entry
                :clipboard-entry
                :make-clipboard-entry
                :clipboard-entry-mode-kind
                :clipboard-entry-text-data
                :clipboard-entry-geometry-logical
                :clipboard-entry-geometry-visual
                :clipboard-entry-geometry-vertical
                :clipboard-entry-timestamp)
  (:export
   :canonical-cursor-pos
   :copy-selection
   :copy-vertical-patch
   :cut-selection
   :cut-vertical-patch
   :paste-linear
   :paste-linear-geom
   :paste-rectangular-geom
   :paste-visual-rectangular-geom
   :paste-vertical-geom
   :apply-vertical-parallel
   :paste-vertical-parallel-geom
   :paste-clipboard-entry
   :paste-from-geometry
   :paste-clipboard))

(in-package :gl-editor.clipboard.clipboard)

;;; ------------------------------------------------------------
;;; Helpers
;;; ------------------------------------------------------------

#+(or)
(defun canonical-cursor-pos (editor)
  (let* ((canon (editor-canonical-selection editor))
         (start (canonical-selection-logical-start canon)))
    (values (car start) (cdr start))))

(defun canonical-cursor-pos (editor)
  (let* ((canon (editor-canonical-selection editor)))
    (if (canonical-selection-active-p canon)
        (let ((start (canonical-selection-logical-start canon)))
          (values (car start) (cdr start)))
        ;; no active selection → use actual cursor
        (values (editor-cursor-y editor)
                (editor-cursor-x editor)))))

(defun %join-lines (lines)
  (with-output-to-string (out)
    (loop for line in lines
          for i from 0 do
          (write-string line out)
          (when (< i (1- (length lines)))
            (write-char #\Newline out)))))

;;; ------------------------------------------------------------
;;; COPY
;;; ------------------------------------------------------------

(defun copy-selection (editor)
  (when (selection-active-p editor)
    (let* ((geom (extract-selection-geometry-canonical editor))
           (mode (selection-geometry-mode-kind geom))
           (text-data
            (case mode
              (:linear
               (extract-selection editor))
              (:rectangular
               (selection-geometry-logical-lines geom))
              (:ladder-rectangular
               (selection-geometry-logical-lines geom))
              (:visual-rectangular
               (selection-geometry-visual-lines geom))
              (:vertical
               (copy-vertical-patch editor))))
           (vert-geom
            (when (eq mode :vertical)
              (list :col (editor-vertical-col editor)
                    :start-line (editor-vertical-start-line editor)
                    :end-line   (editor-vertical-end-line editor)))))
      (let ((entry
             (make-clipboard-entry
              :mode-kind mode
              :text-data text-data
              :geometry-logical (when (member mode '(:linear :rectangular :ladder-rectangular))
                                  geom)
              :geometry-visual (when (eq mode :visual-rectangular)
                                 geom)
              :geometry-vertical (when (eq mode :vertical)
                                   vert-geom)
              :timestamp (get-universal-time))))
        (set-editor-clipboard editor entry)
        entry))))

(defun copy-vertical-patch (editor)
  "Snapshot the current vertical patch into a clipboard-entry."
  (let* ((col  (editor-vertical-col editor))
         (y0   (editor-vertical-start-line editor))
         (y1   (editor-vertical-end-line editor))
         (buf  (editor-buffer editor)))
    (when (and col y0 y1)
      (let* ((block
               (loop for y from y0 below y1
                     collect
                     (let* ((line (buffer-line buf y))
                            (len  (length line)))
                       (if (< col len)
                           (subseq line col (1+ col))
                           ""))))
             (vert-geom (list :col col
                              :start-line y0
                              :end-line   y1))
             (entry
              (make-clipboard-entry
               :mode-kind :vertical
               :text-data block
               :geometry-logical nil
               :geometry-visual  nil
               :geometry-vertical vert-geom
               :timestamp (get-universal-time))))
        (set-editor-clipboard editor entry)
        entry))))

;;; ------------------------------------------------------------
;;; CUT
;;; ------------------------------------------------------------

(defun cut-selection (editor)
  (snapshot-editor-state editor)
  (when (selection-active-p editor)
    (case (editor-selection-mode editor)
      (:vertical
       (cut-vertical-patch editor))
      (t
       (let ((entry (copy-selection editor)))
         (delete-selection editor)
	 (collapse-selection editor)
         entry)))))

(defun cut-vertical-patch (editor)
  (snapshot-editor-state editor)
  "Copy + delete the current vertical patch."
  (let ((entry (copy-vertical-patch editor)))
    (when entry
      (let* ((col  (editor-vertical-col editor))
             (y0   (editor-vertical-start-line editor))
             (y1   (editor-vertical-end-line editor))
             (buf  (editor-buffer editor)))
        (loop for y from y0 below y1 do
              (let* ((line (buffer-line buf y))
                     (len  (length line)))
                (when (< col len)
                  (buffer-replace-line buf y
                    (concatenate 'string
                                 (subseq line 0 col)
                                 (subseq line (1+ col))))))))
      (collapse-selection editor)
      entry)))

;;; ------------------------------------------------------------
;;; PASTE (LINEAR)
;;; ------------------------------------------------------------

(defun apply-linear-paste (editor text-lines)
  (let* ((buf   (editor-buffer editor)))
    (multiple-value-bind (cy cx)
        (canonical-cursor-pos editor)
    (let* ((line   (buffer-line buf cy))
           (before (subseq line 0 cx))
           (after  (subseq line cx)))
      ;; first line
      (buffer-replace-line buf cy
        (concatenate 'string before (first text-lines)))
      ;; middle lines
      (loop for l in (rest text-lines)
            for y from (1+ cy) do
            (buffer-insert-line buf y l))
      ;; append tail to last pasted line
      (let* ((last-index (+ cy (length text-lines) -1))
             (last-line  (buffer-line buf last-index)))
        (buffer-replace-line buf last-index
          (concatenate 'string last-line after))
        (setf (editor-cursor-y editor) last-index
              (editor-cursor-x editor) (length (buffer-line buf last-index))))
      	 (collapse-selection editor)))))

(defun paste-linear (editor text)
  (when (selection-active-p editor)
  (delete-selection editor))
  (let* ((parts (split-sequence #\Newline text)))
    (apply-linear-paste editor parts)
    (record-paste-patch editor
                        :linear
                        nil
                        parts
                        nil)
    (setf (editor-cursor-mode editor) :linear
          (editor-cursor-geom editor) :horizontal
          (editor-cursor-mutation editor) :paste-linear
          (editor-selection-active-p editor) nil
          (editor-vertical-col editor) nil
          (editor-vertical-start-line editor) nil
          (editor-vertical-end-line editor) nil)

    (sync-editor->canonical editor)
    (sync-canonical->editor editor)
    (sync-cursor-state editor :mode :logical)))

;;; ------------------------------------------------------------
;;; PASTE (LINEAR GEOMETRY)
;;; ------------------------------------------------------------

(defun paste-linear-geom (editor clipboard)
  (when (selection-active-p editor)
  (delete-selection editor))
  (let* ((geom       (clipboard-entry-geometry-logical clipboard))
         (clip-lines (selection-geometry-logical-lines geom))
         (buf        (editor-buffer editor)))
    (multiple-value-bind (cy cx)
        (canonical-cursor-pos editor)
    ;; first line
    (let* ((line   (buffer-line buf cy))
           (before (subseq line 0 cx))
           (after  (subseq line cx)))
      (buffer-replace-line buf cy
        (concatenate 'string before (first clip-lines))))
    ;; remaining lines
    (loop for l in (rest clip-lines)
          for y from (1+ cy) do
          (buffer-insert-line buf y l))
    ;; cursor update
    (setf (editor-cursor-y editor) (+ cy (length clip-lines) -1)
          (editor-cursor-x editor)
          (length (car (last clip-lines))))
    (setf (editor-cursor-mode editor) :linear
          (editor-cursor-geom editor) :horizontal
          (editor-cursor-mutation editor) :paste-linear
          (editor-vertical-col editor) nil
          (editor-vertical-start-line editor) nil
          (editor-vertical-end-line editor) nil
          (editor-selection-active-p editor) nil)

    (sync-editor->canonical editor)
    (sync-canonical->editor editor)
    (sync-cursor-state editor :mode :logical))))

;;; ------------------------------------------------------------
;;; PASTE (RECTANGULAR)
;;; ------------------------------------------------------------

(defun paste-rectangular-geom (editor geom)
  (when (selection-active-p editor)
  (delete-selection editor))
  (snapshot-editor-state editor)
  (multiple-value-bind (cy cx)
      (canonical-cursor-pos editor)
  (let* ((data  (selection-geometry-logical-lines geom))
         (buf   (editor-buffer editor)))
    ;; grow buffer vertically
    (loop for i from 0 below (length data) do
          (let ((y (+ cy i)))
            (loop while (>= y (buffer-line-count buf)) do
                  (buffer-insert-line buf (buffer-line-count buf) ""))))
    ;; build inverse-lines
    (let* ((inverse-lines
            (loop for i from 0 below (length data)
                  collect
                  (let* ((y    (+ cy i))
                         (line (buffer-line buf y))
                         (len  (length line))
                         (start cx)
                         (end   (+ cx (length (nth i data)))))
                    (subseq line start (min end len))))))
      ;; actual paste
      (loop for i from 0 below (length data) do
            (let* ((y    (+ cy i))
                   (text (nth i data))
                   (line (buffer-line buf y))
                   (len  (length line)))
              (when (< len cx)
                (setf line (concatenate 'string
                                        line
                                        (make-string (- cx len)
                                                     :initial-element #\Space))))
              (buffer-replace-line buf y
                (concatenate 'string
                             (subseq line 0 cx)
                             text
                             (subseq line cx)))))
      (record-paste-patch editor
                          :rectangular
                          geom
                          data
                          inverse-lines)
      (setf (editor-cursor-x editor)
            (+ cx (length (car (last data))))
            (editor-cursor-y editor)
            (+ cy (length data) -1)
            (editor-cursor-mode editor) :rectangular
            (editor-cursor-geom editor) :horizontal
            (editor-cursor-mutation editor) :paste-rectangular
            (editor-vertical-col editor) nil
            (editor-vertical-start-line editor) nil
            (editor-vertical-end-line editor) nil
            (editor-selection-active-p editor) nil)

      (sync-editor->canonical editor)
      (sync-canonical->editor editor)
      (sync-cursor-state editor :mode :logical)))))

;;; ------------------------------------------------------------
;;; PASTE (VISUAL RECTANGULAR)
;;; ------------------------------------------------------------

(defun paste-visual-rectangular-geom (editor geom)
  (when (selection-active-p editor)
  (delete-selection editor))
  (let* ((rows    (selection-geometry-visual-lines geom))
         (vstart  (selection-geometry-visual-start geom))
         (vx      (visual-pos-col vstart))
         (vy      (visual-pos-row vstart))
         (buf     (editor-buffer editor)))
    (loop for i from 0 below (length rows) do
          (let* ((row-text   (nth i rows))
                 (target-vy (+ vy i)))
            (multiple-value-bind (lx ly)
                (visual->logical editor target-vy vx)
              ;; grow buffer
              (loop while (>= ly (buffer-line-count buf)) do
                    (buffer-insert-line buf (buffer-line-count buf) ""))
              (let* ((line (buffer-line buf ly))
                     (len  (length line)))
                (when (< len lx)
                  (setf line (concatenate 'string
                                          line
                                          (make-string (- lx len)
                                                       :initial-element #\Space))))
                (buffer-replace-line buf ly
                  (concatenate 'string
                               (subseq line 0 lx)
                               row-text
                               (subseq line lx)))))))
    (record-paste-patch editor
                        :visual-rectangular
                        geom
                        rows
                        nil)
    (multiple-value-bind (end-lx end-ly)
        (visual->logical editor vy (+ vx (length (first rows))))
      (setf (editor-cursor-x editor) end-lx
            (editor-cursor-y editor) end-ly))
    (setf (editor-cursor-mode editor) :visual-rectangular
          (editor-cursor-geom editor) :horizontal
          (editor-cursor-mutation editor) :paste-visual-rectangular
          (editor-vertical-col editor) nil
          (editor-vertical-start-line editor) nil
          (editor-vertical-end-line editor) nil
          (editor-selection-active-p editor) nil)

    (sync-editor->canonical editor)
    (sync-canonical->editor editor)
    (sync-cursor-state editor :mode :logical)))

;;; ------------------------------------------------------------
;;; PASTE (VERTICAL)
;;; ------------------------------------------------------------

(defun paste-vertical-geom (editor block &optional vert-geom)
  (when (selection-active-p editor)
  (delete-selection editor))
  (snapshot-editor-state editor)
  (multiple-value-bind (cy0 cx)
      (canonical-cursor-pos editor)
  (let* ((block-lines (if (stringp block)
                          (split-sequence #\Newline block)
                          block))
         (block-vec   (coerce block-lines 'vector))
         (cy          cy0)
         (mode        (editor-selection-mode editor))
         (buf         (editor-buffer editor))
         (line-count  (length block-vec))
         (required-lines (+ cy0 line-count)))
    (labels ((ensure-buffer-lines (target-line)
               (loop while (>= target-line (buffer-line-count buf)) do
                     (buffer-insert-line buf (buffer-line-count buf) ""))))
      ;; nominal growth
      (ensure-buffer-lines (1- required-lines))
      ;; clipboard vertical geometry override
      (when vert-geom
        (setf cx  (getf vert-geom :col)
              cy0 (getf vert-geom :start-line)
              cy  cy0)
        (ensure-buffer-lines (+ cy0 line-count -1)))
      ;; paste
      (let ((line-index cy))
        (cond
          ((eq mode :rectangular)
           (loop for row across block-vec do
                 (loop for ch across row do
                       (ensure-buffer-lines cy)
                       (if (editor-global-mode editor)
                           (insert-char-at editor ch cx cy)
                           (replace-char-at editor ch cx cy))
                       (incf cy)
                       (incf line-index))))
          ((eq mode :visual-rectangular)
           (loop for row across block-vec do
                 (loop for ch across row do
                       (ensure-buffer-lines cy)
                       (if (editor-global-mode editor)
                           (insert-char-at editor ch cx cy)
                           (replace-char-at editor ch cx cy))
                       (incf cy)
                       (incf line-index))))
          (t
           (loop for row across block-vec do
                 (loop for ch across row do
                       (ensure-buffer-lines cy)
                       (if (editor-global-mode editor)
                           (insert-char-at editor ch cx cy)
                           (replace-char-at editor ch cx cy))
                       (incf cy)
                       (incf line-index)))))
        (let* ((end-line (max cy0 cy)))
          (ensure-buffer-lines end-line)
          (let ((geom (list :col cx
                            :start-line cy0
                            :end-line   end-line)))
            (record-paste-patch editor :vertical geom block-lines nil)
            (setf (editor-selection-active-p editor) t
                  (editor-selection-mode editor) :vertical
                  (editor-vertical-col editor) cx
                  (editor-vertical-start-line editor) cy0
                  (editor-vertical-end-line editor) end-line
                  (editor-selection-start-x editor) cx
                  (editor-selection-start-y editor) cy0
                  (editor-selection-end-x editor) cx
                  (editor-selection-end-y editor) end-line
                  (editor-cursor-geom editor) :vertical
                  (editor-cursor-mutation editor) :paste-vertical)

            (sync-editor->canonical editor)
            (sync-canonical->editor editor)
            (sync-cursor-state editor :mode :logical))))))))

;;; ------------------------------------------------------------
;;; PASTE (VERTICAL-PARALLEL)
;;; ------------------------------------------------------------

(defun apply-vertical-parallel (editor text-lines)
  (multiple-value-bind (cy cx)
      (canonical-cursor-pos editor)
  (let* ((buf   (editor-buffer editor))
         (row-count (length text-lines)))
    ;; grow buffer
    (loop for i from 0 below row-count do
          (let ((y (+ cy i)))
            (loop while (>= y (buffer-line-count buf)) do
                  (buffer-insert-line buf (buffer-line-count buf) ""))))
    ;; insert rows
    (loop for row in text-lines
          for i from 0 do
          (let* ((y    (+ cy i))
                 (line (buffer-line buf y))
                 (len  (length line))
                 (row-len (length row)))
            (when (< len cx)
              (setf line (concatenate 'string
                                      line
                                      (make-string (- cx len)
                                                   :initial-element #\Space))))
            (let ((splice-end (min (+ cx row-len) (length line))))
              (buffer-replace-line buf y
                (concatenate 'string
                             (subseq line 0 cx)
                             row
                             (subseq line splice-end)))))))))

(defun paste-vertical-parallel-geom (editor block &optional vert-geom)
  (when (selection-active-p editor)
  (delete-selection editor))
  (snapshot-editor-state editor)
  (multiple-value-bind (cy0 cx)
      (canonical-cursor-pos editor)
  (let* ((block-lines (if (stringp block)
                          (split-sequence #\Newline block)
                          block))
         (cy    cy0)
         (buf   (editor-buffer editor)))
    (when vert-geom
      (setf cx  (getf vert-geom :col)
            cy0 (getf vert-geom :start-line)
            cy  cy0))
    (apply-vertical-parallel editor block-lines)
    (let* ((end-line (+ cy0 (length block-lines) -1)))
      (let ((geom (list :col cx
                        :start-line cy0
                        :end-line   end-line)))
        (record-paste-patch editor :vertical-parallel geom block-lines nil)
        (setf (editor-selection-active-p editor) t
              (editor-selection-mode editor) :vertical-parallel
              (editor-vertical-col editor) cx
              (editor-vertical-start-line editor) cy0
              (editor-vertical-end-line editor) end-line
              (editor-selection-start-x editor) cx
              (editor-selection-start-y editor) cy0
              (editor-selection-end-x editor) cx
              (editor-selection-end-y editor) end-line
              (editor-cursor-geom editor) :vertical-parallel
              (editor-cursor-mutation editor) :paste-vertical-parallel)

        (sync-editor->canonical editor)
        (sync-canonical->editor editor)
        (sync-cursor-state editor :mode :logical))))))

;;; ------------------------------------------------------------
;;; PASTE ENTRY / FROM GEOMETRY / CLIPBOARD
;;; ------------------------------------------------------------

(defun paste-clipboard-entry (editor entry)
  (case (clipboard-entry-mode-kind entry)
    (:linear
     (paste-linear editor (clipboard-entry-text-data entry)))
    (:rectangular
     (let ((geom (clipboard-entry-geometry-logical entry)))
       (if geom
           (paste-rectangular-geom editor geom)
           (paste-linear editor (%join-lines (clipboard-entry-text-data entry))))))
    (:ladder-rectangular
     (let ((geom (clipboard-entry-geometry-logical entry)))
       (if geom
           (paste-rectangular-geom editor geom)
           (paste-linear editor (%join-lines (clipboard-entry-text-data entry))))))
    (:visual-rectangular
     (let ((geom (clipboard-entry-geometry-visual entry)))
       (when geom
         (paste-visual-rectangular-geom editor geom))))
    (:vertical
     (paste-vertical-geom editor
                          (clipboard-entry-text-data entry)
                          (clipboard-entry-geometry-vertical entry)))
    (t
     (paste-linear editor
                   (etypecase (clipboard-entry-text-data entry)
                     (string (clipboard-entry-text-data entry))
                     (list   (%join-lines (clipboard-entry-text-data entry))
                     (vector (%join-lines (coerce (clipboard-entry-text-data entry)
                                                  'list)))))))))

(defun paste-from-geometry (editor geom text-data)
  (let ((mode (selection-geometry-mode-kind geom)))
    (case mode
      (:linear
       (paste-linear editor
                     (etypecase text-data
                       (string text-data)
                       (list   (%join-lines text-data))
                       (vector (%join-lines (coerce text-data 'list))))))
      (:rectangular
       (paste-rectangular-geom editor geom))
      (:ladder-rectangular
       (paste-rectangular-geom editor geom))
      (:visual-rectangular
       (paste-visual-rectangular-geom editor geom))
      (:vertical
       (paste-vertical-geom editor text-data
                            (list :col (editor-vertical-col editor)
                                  :start-line (editor-vertical-start-line editor)
                                  :end-line   (editor-vertical-end-line editor))))
      (t
       (paste-linear editor
                     (etypecase text-data
                       (string text-data)
                       (list   (%join-lines text-data))
                       (vector (%join-lines (coerce text-data 'list)))))))))

(defun paste-clipboard (editor)
  (let ((clip (editor-clipboard editor)))
    (when clip
      (paste-clipboard-entry editor clip))))
