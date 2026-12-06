(defpackage :gl-editor.commands.commands
  (:use :cl)

  ;; config
  (:import-from :gl-editor.core.config
                :*current-editor*
                :*atlas*)

  ;; document
  (:import-from :gl-editor.core.document
		:boundary
		:make-boundary
		:boundary-type

		:internal-boundary
		:make-internal-boundary
		:internal-boundary-boundary-type
		:internal-boundary-kind
		:internal-boundary-owner
		:internal-boundary-target-node

		:document-line
		:make-document-line
		:document-line-segments

		:document-position
                :make-document-position
                :document-position-line
                :document-position-logical-column
                :document-position-anchor
		:document-position-kind

		:segment
		:make-segment
		:segment-type

		;; segment-boundary
		#:segment-boundary
		#:make-segment-boundary
		#:segment-boundary-type
		#:segment-boundary-boundary-kind
		
		;; intra-segment-boundary
		#:intra-segment-boundary
		#:make-intra-segment-boundary
		#:intra-segment-boundary-type
		#:intra-segment-boundary-boundary-type
		#:intra-segment-boundary-kind
		#:intra-segment-boundary-owner
		#:intra-segment-boundary-target-node
		
		:text-segment
		:make-text-segment
		:text-segment-text
		:text-segment-p

		:math-segment
		:make-math-segment
		:math-segment-source
		:math-segment-entry-boundary
		:math-segment-ast
		:math-segment-exit-boundary
		:math-segment-caret
		:math-segment-p

		:segment-boundary
		:make-segment-boundary
		:segment-boundary-type
		:segment-boundary-boundary-kind

		:math-anchor
		:make-math-anchor
		:math-anchor-node
		:math-anchor-region
		:math-anchor-offset
		:math-anchor-role
		:string->document-line
		:document-line-text
		:document-line-math
		:document-line-segment-count
		)
  
  ;; buffer-core
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-line
                :buffer-lines
                :buffer-line-count
                :buffer-undo-stack
                :buffer-replace-line
                :buffer-insert-line
                :buffer-delete-line
                :buffer-copy-lines
                :buffer-set-lines
                :buffer-offset->flat
                :buffer-flat->offset
                :buffer-undo
                :buffer-redo)

  ;; match
  (:import-from :gl-editor.core.search.match
                :match-column
                :match-line)

  ;; search-ui
  (:import-from :gl-editor.core.search.search-ui
                :editor-search-state-ui-state
                :search-ui-state-replacement)

  ;; glyph-atlas
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas-line-height)

  ;; terminal-state
  (:import-from :gl-editor.core.terminal.terminal-state
                :terminal
                :make-terminal
                :terminal-active-p
                "SETF TERMINAL-ACTIVE-P"
                :terminal-mode
                "SETF TERMINAL-MODE"
                :terminal-cursor-x
                "SETF TERMINAL-CURSOR-X"
                :terminal-cursor-y
                "SETF TERMINAL-CURSOR-Y"
                :terminal-scroll-x
                "SETF TERMINAL-SCROLL-X"
                :terminal-scroll-y
                "SETF TERMINAL-SCROLL-Y"
                :terminal-viewport
                "SETF TERMINAL-VIEWPORT"
                :terminal-viewport-x
                "SETF TERMINAL-VIEWPORT-X"
                :terminal-viewport-y
                "SETF TERMINAL-VIEWPORT-Y"
                :terminal-viewport-width
                "SETF TERMINAL-VIEWPORT-WIDTH"
                :terminal-viewport-height
                "SETF TERMINAL-VIEWPORT-HEIGHT"
                :terminal-lines
                "SETF TERMINAL-LINES"
                :terminal-input-line
                "SETF TERMINAL-LINE")

  ;;editor-state
  (:import-from :gl-editor.core.editor.editor-state
                :editor
                :editor-buffer
                :editor-cursor-geom
                :editor-cursor-x
                :editor-cursor-y
		:editor-cursor-boundary
		:editor-cursor-boundary-affinity
		:editor-goal-column
                :editor-cursor-mode
                :editor-cursor-geom
                :editor-cursor-mutation
                :editor-scroll-x
                :editor-scroll-y
                :editor-selection-active-p
                :editor-selection-mode
                :editor-selection-start-x
                :editor-selection-start-y
                :editor-selection-end-x
                :editor-selection-end-y
                :editor-clipboard
                :editor-undo-stack
                :editor-redo-stack
                :editor-undo-in-progress
                :editor-paste-ring
                :editor-paste-ring-index
                :editor-global-mode
                :editor-wrap-mode
                :editor-visual-lines
                :editor-visual-layout-mode
                :editor-visual-layout-exclusive
                :editor-visual-layout-inclusive
                :editor-status-message
                :editor-status-message-clear-time
                :editor-follow-cursor-p
                :set-editor-status-message
                :editor-vertical-col
                :editor-vertical-start-line
                :editor-vertical-end-line
                :editor-vertical-prev-mode
                :editor-search-state
                :editor-viewport
                :editor-viewport-height
                :editor-viewport-width
                :editor-terminal
                :recompute-max-buffer-width
                :snapshot-editor-state)

  ;; replace-engine
  (:import-from :gl-editor.core.replace.replace-engine
                :replace-next
                :replace-all
                :replace-match)

  ;; display-map
  (:import-from :gl-editor.core.state-dependents.display-map
		:display->source)

  ;; visual-lines
  (:import-from :gl-editor.core.state-dependents.visual-lines
		:fragment-logical->source
		:fragment-source->logical
		:visual-layout-display-map
                :visual-layout-fragments
                :visual-layout-default-line-height
		:visual-fragment-segment
		:visual-fragment-v-col-start
		:visual-fragment-v-col-end
		:visual-fragment-logical-line
		:visual-fragment-logical-start
		:visual-fragment-logical-end
		:visual-fragment-source-start
		:visual-fragment-source-end
		:visual-fragment-projection-kind
                :logical->visual
                :visual->logical)

  ;; visual-lines
  (:import-from :gl-editor.core.state-dependents.visual-lines
		
		:measure-segment-width
		:visible-line-end
		
		:visual-layout-display-map

		:visual-row-fragment-indices
		:visual-layout-fragments
                :visual-layout-default-line-height
                :visual-layout-rows
                :visual-layout-total-rows
		:visual-fragment-type
		:visual-fragment-pos
		:visual-fragment-width
                :visual-fragment-v-col-start
                :visual-fragment-v-col-end
		:visual-fragment-segment
		:visual-fragment-logical-line
		:visual-fragment-logical-start
		:visual-fragment-logical-end
		:visual-fragment-source-start
		:visual-fragment-source-end
                :logical->visual
                :visual->logical
                :find-fragment-in-row
                :prev-fragment-in-row
                :next-fragment-in-row
		:pixel-x->logical
		:pixel-y->logical
		)
  
  ;; layout
  (:import-from :gl-editor.core.state-dependents.layout
		:fragment-edit-position
		:fragments-at-position
		:text-fragment-at-boundary
                :layout-buffer)

  ;; cursor-state
  (:import-from :gl-editor.core.state-dependents.cursor-state
                :sync-cursor-state)

  ;; search-commands
  (:import-from :gl-editor.core.search.search-commands.search-commands
                :search-open
                :search-close
                :search-update-pattern
                :search-update-replacement
                :search-next
                :search-previous
                :search-replace-next
                :search-replace-previous
                :search-replace-all
                :search-confirm)

  ;; selection
  (:import-from :gl-editor.selection.selection
                :selection-active-p
                :clear-selection)

  ;; selection-geometry
  (:import-from :gl-editor.selection.selection-geometry
                :delete-selection-logical)

  ;; selection-controller
  (:import-from :gl-editor.selection.selection-controller
                :collapse-selection
                :start-vertical-overlay
                :end-vertical-overlay)

  ;; editor
  (:import-from :gl-editor.render.editor
		:recompute-editor-geometry
		:recompute-layout
                :toggle-follow-cursor
                :toggle-terminal)

  ;; file-action
  (:import-from :gl-editor.file-actions.file-action
                :load-file-action
                :save-file-action
                :close-current-buffer
                :revert-current-buffer
                :switch-to-buffer
                :switch-to-buffer-by-path
                :next-buffer
                :previous-buffer)

  ;; file-browser
  (:import-from :gl-editor.browsers.file-browser
                :show-file-browser)

  ;; movement
  (:import-from :gl-editor.commands.movement
		:handle-stored-boundary-left
		:handle-stored-boundary-right
		:select-fragment-for-left-movement
		:select-fragment-for-right-movement
                :%backward-pos
                :%forward-pos
                :page-up
                :page-down)

  ;; clipboard-entry
  (:import-from :gl-editor.clipboard.clipboard-entry
                :clipboard-entry
                :clipboard-entry-mode-kind
                :clipboard-entry-text-data
                :clipboard-entry-geometry-logical
                :clipboard-entry-geometry-visual
                :clipboard-entry-geometry-vertical
                :clipboard-entry-timestamp)

  ;; clipboard
  (:import-from :gl-editor.clipboard.clipboard
                :copy-selection
                :copy-vertical-patch
                :cut-selection
                :cut-vertical-patch
                :paste-patch-mode
                :paste-rectangular-geom
                :paste-vertical-geom
                :paste-vertical-parallel-geom
                :paste-clipboard
                )

  ;; replay
  (:import-from :gl-editor.clipboard.replay
                :replay-rectangular
                :replay-linear
                :replay-vertical
                :replay-visual-rectangular
                :replay-cut)

  ;; block-ops
  (:import-from :gl-editor.ops.block-ops
                :transpose-block
                :rotate-block-90
                :column-insert
                :fill-rectangle
                :make-geometry-from-block)

  ;; visual-layout-helpers
  (:import-from :gl-editor.commands.visual-layout-helpers
                :toggle-visual-layout-mode
                :sync-editor-visual-coordinates
                :recompute-cursor-visual-position
                :recompute-selection-visual-position)

  (:export
   :insert-newline
   :insert-character
   :join-lines
   :delete-backward
   :delete-forward
   :copy-selection-command
   :cut-selection-command
   :paste-command
   :paste-command-vertical
   :paste-command-vertical-parallel
   :undo-command
   :redo-command
   :transpose-command
   :rotate-command
   :column-insert-command
   :fill-rectangle-command
   :start-vertical-overlay-command
   :end-vertical-overlay-command
   :load-file-command
   :save-buffer-command
   :close-buffer-command
   :revert-buffer-command
   :switch-buffer-command
   :switch-to-buffer-by-path-command
   :next-buffer-command
   :previous-buffer-command
   :page-up-command
   :page-down-command
   :search-open-command
   :search-close-command
   :search-update-pattern-command
   :search-next-command
   :search-previous-command
   :search-replace-next-command
   :search-replace-previous-command
   :search-replace-all-command
   :search-confirm-command
   :toggle-terminal-command
   :terminal-set-mode-command
   :toggle-follow-cursor-command
   :toggle-global-mode
   :toggele-visual-layout-mode-command
   :replay-last-paste
   ))

(in-package :gl-editor.commands.commands)

;; helpers
(defun %in-vertical-patch-p (editor)
  "Return T if cursor is inside the vertical patch geometry."
  (let ((col (editor-vertical-col editor))
        (y0  (editor-vertical-start-line editor))
        (y1  (editor-vertical-end-line editor))
        (cx  (editor-cursor-x editor))
        (cy  (editor-cursor-y editor)))
    (and col y0 y1
         (= cx col)
         (>= cy y0)
         (<= cy y1))))

(defun %exit-vertical-geometry-if-needed (editor)
  (unless (%in-vertical-patch-p editor)
    ;; leave vertical cursor geometry
    (setf (editor-cursor-geom editor) :horizontal)))


(defun boundary-fragment-p (frag)
  (typep (visual-fragment-segment frag)
         'boundary))

(defun boundary-segment-p (frag)
  (typep (visual-fragment-segment frag)
	 'intra-segment-boundary))

(defun content-fragment-p (frag)
  (not (boundary-fragment-p frag)))

(defun math-fragment-p (frag)
  (typep (visual-fragment-segment frag)
	 'math-segment))

(defun find-fragment-candidate-of-type
    (candidates type)

  (find-if
   (lambda (f)
     (typep
      (visual-fragment-type f)
      type))
   candidates))

(defun find-segment-candidate-of-type
    (candidates type)

  (find-if
   (lambda (f)
     (typep
      (visual-fragment-segment f)
      type))
   candidates))

(defun find-segment-boundary-fragment (candidates kind)
  (find-if
   (lambda (frag)
     (let ((segment (visual-fragment-segment frag)))
       (and (typep segment 'segment-boundary)
            (eq (segment-boundary-boundary-kind segment)
                kind))))
   candidates))

(defun math-fragment-at-left-boundary (candidates logical-col)
  (find-if
   (lambda (frag)
     (and (math-fragment-p frag)
          (= logical-col
             (visual-fragment-logical-start frag))))
   candidates))

(defun math-fragment-at-right-boundary (candidates logical-col)
  (find-if
   (lambda (frag)
     (and (math-fragment-p frag)
          (= logical-col
             (visual-fragment-logical-end frag))))
   candidates))

;;; ------------------------------------------------------------
;;; Insert newline at logical cursor
;;; ------------------------------------------------------------

(defun insert-newline (editor)
  (snapshot-editor-state editor)

  (let* ((buf   (editor-buffer editor))
         (y    (editor-cursor-y editor))
         (x    (editor-cursor-x editor))
         (line  (buffer-line buf y))
         (left  (subseq line 0 x))
         (right (subseq line x))

	 (layout (editor-visual-lines editor))
	 (frags  (visual-layout-fragments layout))	 

	 (candidates
	  (fragments-at-position
	   frags
	   (editor-cursor-y editor)
	   (editor-cursor-x editor)))
	 
	 (frag
	  (or
	   
	   (and (eq (editor-cursor-boundary-affinity editor)
		    :text-before-math)
		(text-fragment-at-boundary
		 candidates
		 :text-before-math
		 (editor-cursor-x editor)))
	   
	   ;; If we are already at a stored boundary, use its owning math fragment.
	   (and (editor-cursor-boundary editor)
		(find-segment-candidate-of-type
		 candidates
		 'math-segment))

	   ;; At the math start, allow the math-left logic to see the math fragment.
	   (math-fragment-at-left-boundary
	    candidates
	    (editor-cursor-x editor))

	   (and (eq (editor-cursor-boundary-affinity editor)
		    :text-after-math)
		(text-fragment-at-boundary
		 candidates
		 :text-after-math
		 (editor-cursor-x editor)))	     

	   
	   ;; Preserve the existing selection behavior elsewhere.
	   
	   (find-if
            (lambda (f)
              (and (= (visual-fragment-logical-line f) y)
                   (>= x (visual-fragment-logical-start f))
                   (<= x (visual-fragment-logical-end f))))
            (visual-layout-fragments layout))

	   ))
	 
	 (fragment-boundary
	  (find-fragment-candidate-of-type
	   candidates
	     'boundary))
	 
	 (segment-boundary
	  (find-segment-candidate-of-type
	   candidates
	   'segment-boundary))
	 
	 (entry-boundary
	  (find-segment-boundary-fragment candidates :entry))
	 
	 (math-frag
	    (find-segment-candidate-of-type
             candidates
             'math-segment))
	 
	 #|
	 (frag
          (find-if
           (lambda (f)
             (and (= (visual-fragment-logical-line f) cy)
                  (>= cx (visual-fragment-logical-start f))
                  (<= cx (visual-fragment-logical-end f))))
         (visual-layout-fragments layout)))
	 |#
	 )

    (when (editor-cursor-boundary editor)
      (when (handle-stored-boundary-left editor candidates)
	(setf (editor-cursor-mutation editor) :insert-newline)
	(%exit-vertical-geometry-if-needed editor)
	(return-from insert-newline t)))

    (when (editor-cursor-boundary editor)
      (when (handle-stored-boundary-right editor candidates)
	(setf (editor-cursor-mutation editor) :insert-newline)
	(%exit-vertical-geometry-if-needed editor)
	(return-from insert-newline t)))
    
    (when frag
      (let* ((sx    (fragment-edit-position frag x))
             (left  (subseq line 0 sx))
             (right (subseq line sx)))

	(when (typep (visual-fragment-segment frag) 'math-segment)
	  (let* ((source  (math-segment-source (visual-fragment-segment frag)))
		 (new-source
		  (concatenate 'string
			       (subseq source 0 sx)
			       (string #\Newline)
			       (subseq source sx))))
	    (setf source
		  new-source)
	     
	    (format t "~&NEW-SOURCE=~S~%" new-source)
	    
	    (return-from insert-newline t)))
	
	  ;; Replace current line with left part
	  (buffer-replace-line buf y left)
	  
	  ;; Insert right part at cy+1
	  (buffer-insert-line buf (1+ y) right)
	  
	  ;; Move cursor to start of new line
	  (incf (editor-cursor-y editor))
	  (setf (editor-cursor-x editor) 0)
	  
	  (sync-cursor-state editor)))))

;;; ------------------------------------------------------------
;;; Insert character at logical cursor
;;; ------------------------------------------------------------

(defun insert-character (editor ch)
  (snapshot-editor-state editor)

  (let* ((buf   (editor-buffer editor))
         (x     (editor-cursor-x editor))
         (y     (editor-cursor-y editor))
         (line  (buffer-line buf y))

	 (layout (editor-visual-lines editor))
	 (frags  (visual-layout-fragments layout))

	 (candidates
	  (fragments-at-position
	   frags
	   (editor-cursor-y editor)
	   (editor-cursor-x editor)))
	 
	 (frag
	  (or
	   
	   (and (eq (editor-cursor-boundary-affinity editor)
		    :text-before-math)
		(text-fragment-at-boundary
		 candidates
		 :text-before-math
		 (editor-cursor-x editor)))
	   
	   ;; If we are already at a stored boundary, use its owning math fragment.
	   (and (editor-cursor-boundary editor)
		(find-segment-candidate-of-type
		 candidates
		 'math-segment))


	   ;; At the math start, allow the math-left logic to see the math fragment.
	   (math-fragment-at-left-boundary
	    candidates
	    (editor-cursor-x editor))

	   (and (eq (editor-cursor-boundary-affinity editor)
		    :text-after-math)
		(text-fragment-at-boundary
		 candidates
		 :text-after-math
		 (editor-cursor-x editor)))	     
	   
	   ;; Preserve the existing selection behavior elsewhere.
	   #|
	   (select-fragment-for-left-movement
	    candidates
	    (editor-cursor-x editor))
	   |#
	   
	   (find-if
            (lambda (f)
              (and (= (visual-fragment-logical-line f) y)
                   (>= x (visual-fragment-logical-start f))
                   (<= x (visual-fragment-logical-end f))))
            (visual-layout-fragments layout))

	   ))
	 
	 (fragment-boundary
	  (find-fragment-candidate-of-type
	   candidates
	     'boundary))
	 
	 (segment-boundary
	  (find-segment-candidate-of-type
	   candidates
	   'segment-boundary))
	 
	 (entry-boundary
	  (find-segment-boundary-fragment candidates :entry))
	 
	 (math-frag
	    (find-segment-candidate-of-type
             candidates
             'math-segment))
	 
	 #|
	 (frag
          (find-if
           (lambda (f)
             (and (= (visual-fragment-logical-line f) y)
                  (>= x (visual-fragment-logical-start f))
                  (<= x (visual-fragment-logical-end f))))
           (visual-layout-fragments layout)))
	 |#
	 )

    (when (editor-cursor-boundary editor)
      (when (handle-stored-boundary-left editor candidates)
	(setf (editor-cursor-mutation editor) :insert-character)
	(%exit-vertical-geometry-if-needed editor)
	(return-from insert-character t)))

    (when (editor-cursor-boundary editor)
      (when (handle-stored-boundary-right editor candidates)
	(setf (editor-cursor-mutation editor) :insert-character)
	(%exit-vertical-geometry-if-needed editor)
	(return-from insert-character t)))

    
    (when frag
      (format t "~&vis-frag-type=~A~%" (type-of (visual-fragment-segment frag)))
      (format t
	      "~&INSERT FRAG logical=[~A,~A] source=[~A,~A] kind=~A~%"
	      (visual-fragment-logical-start frag)
	      (visual-fragment-logical-end frag)
	      (visual-fragment-source-start frag)
	      (visual-fragment-source-end frag)
	      (visual-fragment-projection-kind frag)))
    
        (format t
		"~&INSERT x=~A y=~A len=~A~%"
		x y (length line))
	
	(format t
		"~&LINE=~S~%"
		line)

	(when frag
	  (let ((sx (fragment-edit-position frag x)))
	    (format t
		    "~&INSERT logical-x=~A source-x=~A~%"
		    x sx)

	      ;; insert char
	      (when (and line x sx)
		(buffer-replace-line buf y
				     (concatenate 'string
						  (subseq line 0 sx)
						  (string ch)
						  (subseq line sx))))
    ))
    ;; move cursor right
    (setf (editor-cursor-x editor) (1+ x))

    (sync-cursor-state editor)))

(defun join-lines (lines)
  "Join a list of strings with newline characters."
  (with-output-to-string (out)
    (loop for line in lines
          for i from 0
          do
          (write-string line out)
          (when (< i (1- (length lines)))
            (write-char #\Newline out)))))

;;; ------------------------------------------------------------
;;; Delete backward (Backspace)
;;; ------------------------------------------------------------

(defun delete-backward (editor)
  (snapshot-editor-state editor)

  ;; If selection active → delegate deletion
  (when (selection-active-p editor)
    (delete-selection-logical editor)
    (clear-selection editor)
    (sync-cursor-state editor)
    (return-from delete-backward))

  (let* ((buf   (editor-buffer editor))
         (x     (editor-cursor-x editor))
         (y     (editor-cursor-y editor))

         (layout (editor-visual-lines editor))

         (frag
          (find-if
           (lambda (f)
             (and (= (visual-fragment-logical-line f) y)
                  (>= x (visual-fragment-logical-start f))
                  (<= x (visual-fragment-logical-end f))))
           (visual-layout-fragments layout))))

        (when frag
          (let* ((line (buffer-line buf y))
                (sx (min (fragment-edit-position frag x) (length line))))
            (format t
                    "~&INSERT logical-x=~A source-x=~A~%"
                    x sx)
            (format t "~&vis-frag-type=~A~%" (type-of (visual-fragment-segment frag)))

            (cond

              ;; start of line, not first line
              ((and (= sx 0)
                    (> y 0))

               (let* ((prev-line (buffer-line buf (1- y)))
                      (curr-line (buffer-line buf y))
                      (new-line  (concatenate 'string prev-line curr-line)))

                 (buffer-delete-line buf y)
                 (buffer-replace-line buf (1- y) new-line)

                 (setf (editor-cursor-y editor) (1- y)
                       (editor-cursor-x editor) (length prev-line))))

              ;; ============================================================
              ;; VISUAL DELETE (wrap-mode ON)
              ;; ============================================================
              ((editor-wrap-mode editor)
               ;; Convert logical → visual
               (multiple-value-bind (vx vy)
                   (logical->visual editor y x)
                 (let ((new-vx (max 0 (1- vx))))
                   ;; Convert visual → logical
                   (multiple-value-bind (lx ly)
                       (visual->logical editor vy new-vx)
                     ;; Delete logical char at (lx, ly)
                     (let* ((line (buffer-line buf ly)))
                       (when (> sx 0))
                       (buffer-replace-line buf ly
                                            (concatenate 'string
                                                         (subseq line 0 (1- sx))
                                                         (subseq line sx))))
                     ;; Move cursor logically to (lx-1, ly)
                     ;;(setf (editor-cursor-x editor) (max 0 lx)
                     ;;      (editor-cursor-y editor) ly)))))

                     (if (and frag (typep (visual-fragment-segment frag) 'math-segment))
                         (setf (editor-cursor-x editor) (max 0 lx)
                               (editor-cursor-y editor) ly)
                         (setf (editor-cursor-x editor) (max 0 sx)
                               (editor-cursor-y editor) ly))
                     ))))

              ;; ============================================================
              ;; LOGICAL DELETE (wrap-mode OFF)
              ;; ============================================================
              ((> x 0)
               (let* ((line (buffer-line buf y)))
                 (buffer-replace-line buf y
                                      (concatenate 'string
                                                   (subseq line 0 (1- sx))
                                                   (subseq line sx)))
                 (setf (editor-cursor-x editor) (1- x))))

              ;; merge with previous line (unchanged)
              ((> y 0)
               (let* ((prev-line (buffer-line buf (1- y)))
                      (curr-line (buffer-line buf y))
                      (new-line  (concatenate 'string prev-line curr-line)))
                 (buffer-delete-line buf y)
                 (buffer-replace-line buf (1- y) new-line)
                 (setf (editor-cursor-y editor) (1- y)
                       (editor-cursor-x editor) (length prev-line))))

              (t nil))

            (sync-cursor-state editor)))))

;;; ------------------------------------------------------------
;;; Delete forward (Delete key)
;;; ------------------------------------------------------------

(defun delete-forward (editor)
  (snapshot-editor-state editor)

  ;; If selection active → same as backward
  (when (selection-active-p editor)
    (delete-backward editor)
    (return-from delete-forward))

  (let* ((buf   (editor-buffer editor))
         (x     (editor-cursor-x editor))
         (y     (editor-cursor-y editor))

	 (layout (editor-visual-lines editor))

	 (frag
          (find-if
           (lambda (f)
             (and (= (visual-fragment-logical-line f) y)
                  (>= x (visual-fragment-logical-start f))
                  (<= x (visual-fragment-logical-end f))))
           (visual-layout-fragments layout))))

	(when frag
	  (let ((sx (fragment-edit-position frag x)))
	    (format t
		    "~&INSERT logical-x=~A source-x=~A~%"
		    x sx)
    
    (multiple-value-bind (nx ny moved-p)
        (%forward-pos editor x y)
      (unless moved-p
        (sync-cursor-state editor)
        (return-from delete-forward))

      (let* ((line (buffer-line buf ny))
             (len  (length line)))
        (when (<= nx len)
          (buffer-replace-line buf ny
                (concatenate 'string
                             (subseq line 0 sx)
                             (subseq line (1+ sx)))))
        ;; cursor stays at original logical position
        (setf (editor-cursor-x editor) x
              (editor-cursor-y editor) y))))

  (sync-cursor-state editor))))

;;; ------------------------------------------------------------
;;; Copy selection (command wrapper)
;;; ------------------------------------------------------------

(defun copy-selection-command (editor)
  (cond
    ;; vertical selection → vertical copy
    ((eq (editor-selection-mode editor) :vertical)
     (let ((entry (copy-vertical-patch editor)))
       (when (typep entry 'clipboard-entry)
         (let ((text (clipboard-entry-text-data entry)))
           (etypecase text
             (string text)
             (list (join-lines text))
             (vector
              (with-output-to-string (out)
                (loop for i from 0 below (length text) do
                      (write-string (aref text i) out)
                      (when (< i (1- (length text)))
                        (write-char #\Newline out))))))))))

    ;; all other modes → normal copy-selection
    (t
     (let ((clip (copy-selection editor)))
       (cond
         ((typep clip 'clipboard-entry)
          (let ((text (clipboard-entry-text-data clip)))
            (etypecase text
              (string text)
              (list (join-lines text))
              (vector
               (with-output-to-string (out)
                 (loop for i from 0 below (length text) do
                       (write-string (aref text i) out)
                       (when (< i (1- (length text)))
                         (write-char #\Newline out))))))))
         ((and (vectorp clip)
               (>= (length clip) 2))
          (let ((kind (aref clip 0))
                (data (aref clip 1)))
            (declare (ignore kind))
            (etypecase data
              (string data)
              (vector
               (with-output-to-string (out)
                 (loop for i from 0 below (length data) do
                       (write-string (aref data i) out)
                       (when (< i (1- (length data)))
                         (write-char #\Newline out)))))))))))))

;;; ------------------------------------------------------------
;;; Cut selection (command wrapper)
;;; ------------------------------------------------------------

(defun cut-selection-command (editor)
  (cond
    ;; vertical selection → vertical cut
    ((eq (editor-selection-mode editor) :vertical)
     (snapshot-editor-state editor)

     (let ((entry (cut-vertical-patch editor)))
       (when (typep entry 'clipboard-entry)
         (let ((text (clipboard-entry-text-data entry)))
           (etypecase text
             (string text)
             (list (join-lines text))
             (vector
              (with-output-to-string (out)
                (loop for i from 0 below (length text) do
                      (write-string (aref text i) out)
                      (when (< i (1- (length text)))
                        (write-char #\Newline out))))))))))

    ;; all other modes → normal cut-selection
    (t
     (snapshot-editor-state editor)

     (let ((clip (cut-selection editor)))
       (cond
         ((typep clip 'clipboard-entry)
          (let ((text (clipboard-entry-text-data clip)))
            (etypecase text
              (string text)
              (list (join-lines text))
              (vector
               (with-output-to-string (out)
                 (loop for i from 0 below (length text) do
                       (write-string (aref text i) out)
                       (when (< i (1- (length text)))
                         (write-char #\Newline out))))))))
         ((and (vectorp clip)
               (>= (length clip) 2))
          (let ((kind (aref clip 0))
                (data (aref clip 1)))
            (declare (ignore kind))
            (etypecase data
              (string data)
              (vector
               (with-output-to-string (out)
                 (loop for i from 0 below (length data) do
                       (write-string (aref data i) out)
                       (when (< i (1- (length data)))
                         (write-char #\Newline out)))))))))))))

;;; ------------------------------------------------------------
;;; Paste (command wrapper)
;;; ------------------------------------------------------------

(defun paste-command (editor)
  (snapshot-editor-state editor)

  (let ((clip (editor-clipboard editor)))
    (when clip
      (paste-clipboard editor))))

(defun paste-command-vertical (editor)
  (snapshot-editor-state editor)

  (let ((clip (editor-clipboard editor)))
    (when (typep clip 'clipboard-entry)
      (paste-vertical-geom
       editor
       (clipboard-entry-text-data clip)
       (clipboard-entry-geometry-vertical clip)))))

(defun paste-command-vertical-parallel (editor)
  (let ((clip (editor-clipboard editor)))
    (when (typep clip 'clipboard-entry)
      (paste-vertical-parallel-geom
       editor
       (clipboard-entry-text-data clip)
       (clipboard-entry-geometry-vertical clip)))))

;;; ------------------------------------------------------------
;;; Undo (undo)
;;; ------------------------------------------------------------

(defun undo-command (editor)
  (format t "~&[UNDO] before pop: ~A~%"
          (length (editor-undo-stack editor)))
  (let ((snap (pop (editor-undo-stack editor))))
    (when snap
      ;; prevent snapshot during restore
      (setf (editor-undo-in-progress editor) t)
      ;;(snapshot-editor-state editor)

      ;; push CURRENT state into redo-stack (manual snapshot)
      (push (list :lines (buffer-copy-lines (editor-buffer editor))
                  :cx (editor-cursor-x editor)
                  :cy (editor-cursor-y editor)
                  :mode (editor-selection-mode editor)
                  :sel-active (editor-selection-active-p editor)
                  :sel-start-x (editor-selection-start-x editor)
                  :sel-start-y (editor-selection-start-y editor)
                  :sel-end-x (editor-selection-end-x editor)
                  :sel-end-y (editor-selection-end-y editor))
            (editor-redo-stack editor))

      ;; restore buffer (popped state)
      (buffer-set-lines (editor-buffer editor)
                        (copy-seq (getf snap :lines)))

      ;; restore cursor
      (setf (editor-cursor-x editor) (getf snap :cx))
      (setf (editor-cursor-y editor) (getf snap :cy))

      ;; restore selection
      (setf (editor-selection-mode editor) (getf snap :mode))
      (setf (editor-selection-active-p editor) (getf snap :sel-active))
      (setf (editor-selection-start-x editor) (getf snap :sel-start-x))
      (setf (editor-selection-start-y editor) (getf snap :sel-start-y))
      (setf (editor-selection-end-x editor) (getf snap :sel-end-x))
      (setf (editor-selection-end-y editor) (getf snap :sel-end-y))

      ;; IMPORTANT: re-enable snapshots
      (setf (editor-undo-in-progress editor) nil)
      (sync-cursor-state editor)))

  (format t "~&[UNDO] after pop: ~A~%"
          (length (editor-undo-stack editor)))
  )

(defun redo-command (editor)
  (format t "~&[UNDO] before pop: ~A~%"
          (length (editor-undo-stack editor)))

  (let ((snap (pop (editor-redo-stack editor))))
    (when snap
      ;; prevent snapshot during restore
      (setf (editor-undo-in-progress editor) t)
      ;;(snapshot-editor-state editor)

      ;; push CURRENT state into undo-stack (manual snapshot)
      (push (list :lines (buffer-copy-lines (editor-buffer editor))
                  :cx (editor-cursor-x editor)
                  :cy (editor-cursor-y editor)
                  :mode (editor-selection-mode editor)
                  :sel-active (editor-selection-active-p editor)
                  :sel-start-x (editor-selection-start-x editor)
                  :sel-start-y (editor-selection-start-y editor)
                  :sel-end-x (editor-selection-end-x editor)
                  :sel-end-y (editor-selection-end-y editor))
            (editor-undo-stack editor))

      ;; restore (buffer) popped state
      (buffer-set-lines (editor-buffer editor)
                  (copy-seq (getf snap :lines)))

      ;; restore cursor
      (setf (editor-cursor-x editor) (getf snap :cx))
      (setf (editor-cursor-y editor) (getf snap :cy))

      ;; restore selection
      (setf (editor-selection-mode editor) (getf snap :mode))
      (setf (editor-selection-active-p editor) (getf snap :sel-active))
      (setf (editor-selection-start-x editor) (getf snap :sel-start-x))
      (setf (editor-selection-start-y editor) (getf snap :sel-start-y))
      (setf (editor-selection-end-x editor) (getf snap :sel-end-x))
      (setf (editor-selection-end-y editor) (getf snap :sel-end-y))

      ;; IMPORTANT: re-enable snapshots
      (setf (editor-undo-in-progress editor) nil)
      (sync-cursor-state editor)))

  (format t "~&[UNDO] after pop: ~A~%"
          (length (editor-undo-stack editor)))
  )

(defun transpose-command (editor)
  (snapshot-editor-state editor)

  (let* ((clip (editor-clipboard editor))
         (block (clipboard-entry-text-data clip))
         (new-block (transpose-block block)))
    (paste-rectangular-geom editor (make-geometry-from-block new-block))))

(defun rotate-command (editor)
  (snapshot-editor-state editor)

  (let* ((clip (editor-clipboard editor))
         (block (clipboard-entry-text-data clip))
         (new-block (rotate-block-90 block)))
    (paste-vertical-geom editor new-block)))

(defun column-insert-command (editor ch)
  (snapshot-editor-state editor)
  (column-insert editor ch))

(defun fill-rectangle-command (editor ch)
  (snapshot-editor-state editor)
  (fill-rectangle editor ch))

(defun start-vertical-overlay-command (editor)
  ;; only enter if we’re not already in vertical overlay
  (unless (eq (editor-selection-mode editor) :vertical)
    (setf (editor-vertical-prev-mode editor)
          (editor-selection-mode editor))
    ;; reuse existing selection logic; vertical is still a real mode
    (start-vertical-overlay editor)))

(defun end-vertical-overlay-command (editor)
  (when (eq (editor-selection-mode editor) :vertical)
    ;; restore previous mode AFTER clearing selection
    (let ((prev-mode (or (editor-vertical-prev-mode editor)
                         (unless (eq (editor-selection-mode editor)
                                     (or :vertical-parallel :vertical))
                           (editor-selection-mode editor))
			 :linear)))
      ;; now restore previous mode
      (setf (editor-selection-mode editor) prev-mode)
      (end-vertical-overlay editor))))

(defun load-file-command (editor &optional path)
  (if path
      (load-file-action editor path)
      (show-file-browser editor :directory (user-homedir-pathname))))

(defun save-buffer-command (editor &optional path)
  (if path
      (save-file-action editor path)
      (save-file-action editor)))

(defun close-buffer-command (editor)
  (close-current-buffer editor))

(defun revert-buffer-command (editor)
  (revert-current-buffer editor))

(defun switch-buffer-command (editor buf)
  (switch-to-buffer editor buf))

(defun switch-to-buffer-by-path-command (editor path)
  (switch-to-buffer-by-path editor path))

(defun next-buffer-command (editor)
  (next-buffer editor))

(defun previous-buffer-command (editor)
  (previous-buffer editor))

(defun page-up-command (editor)
  (page-up editor))

(defun page-down-command (editor)
  (page-down editor))

;;; Search commands NEW ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defun search-open-command (editor)
  (search-open editor))

(defun search-close-command (editor)
  (search-close editor))

(defun search-update-pattern-command (editor pattern)
  (search-update-pattern editor pattern))

(defun search-update-replacement-command (editor new-replacement)
  (search-update-replacement editor new-replacement))

(defun search-next-command (editor)
  (search-next editor))

(defun search-previous-command (editor)
  (search-previous editor))

(defun search-replace-next-command (editor replacement)
  (search-replace-next editor replacement))

(defun search-replace-previous-command (editor replacement)
  (search-replace-previous editor replacement))

(defun search-replace-all-command (editor replacement)
  (search-replace-all editor replacement))

(defun search-confirm-command (editor pattern)
  (search-confirm editor pattern))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;TERMINAL;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defun toggle-terminal-command (editor)
  (toggle-terminal editor))

(defun terminal-set-mode-command (editor mode)
  (setf (terminal-mode (editor-terminal editor)) mode))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defun toggle-follow-cursor-command (editor)
  (toggle-follow-cursor editor))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(defun toggle-global-mode (editor)
  (setf (editor-global-mode editor)
        (not (editor-global-mode editor)))
  (format t "~&Global mode now: ~A~%"
          (if (editor-global-mode editor)
              "INSERT"
              "REPLACE")))

(defun toggle-visual-layout-mode-command (editor)
  (let ((new-mode (toggle-visual-layout-mode editor)))
    (set-editor-status-message editor
                               (format nil "V-Layout: ~a" new-mode))))

(defun replay-last-paste (editor)
  (let* ((ring (editor-paste-ring editor))
         (idx (editor-paste-ring-index editor))
         (patch (nth idx ring)))
    (when patch
      ;; NEW: selection mode follows patch mode
      (setf (editor-selection-mode editor)
            (paste-patch-mode patch))

      (case (paste-patch-mode patch)
        (:linear            (replay-linear editor patch))
        (:rectangular       (replay-rectangular editor patch))
        (:ladder-rectangular (replay-rectangular editor patch))
        (:visual-rectangular (replay-visual-rectangular editor patch))
        (:vertical          (replay-vertical editor patch))
        (:cut               (replay-cut editor patch))
        (t                  (replay-linear editor patch)))

      ;; advance ring index
      (setf (editor-paste-ring-index editor)
            (mod (1+ idx) (length ring)))
      (format t "~&Replay ring: ~S~%" (editor-paste-ring editor)))))
