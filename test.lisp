
;;; ------------------------------------------------------------
;;; Pure logical movement (horizontal + vertical)
;;; ------------------------------------------------------------

;; Now with transition to the canonical

(defun math-left
    (segment offset atlas)

  (let* ((layout
           (math-segment-layout
            segment
            atlas))

         (site
           (math-offset->site
            segment
            offset
            atlas)))

    (when site
      (let ((next-site
             (caret-site-left
              layout
              site)))

        (and next-site
             (math-caret-site-offset next-site))))))

(defun move-left (editor)
  ;;(error "MOVE-LEFT")
  (format t "~&MOVE-LEFT CALLED~%")
  
  (multiple-value-bind (vx vy)
          (logical->visual editor
                           (editor-cursor-y editor)
                           (editor-cursor-x editor))

    (let* ((layout     (editor-visual-lines editor))
	  (rows       (visual-layout-rows layout))
          (total-rows (visual-layout-total-rows layout))
	  (cur-vy     (min vy (max 0 (1- total-rows))))

	  #|
	   (frag
	   (find-if
	   (lambda (f)
	   (and (= (visual-fragment-logical-line f)
	   (editor-cursor-y editor))
	   (>= (editor-cursor-x editor)
	   (visual-fragment-logical-start f))
	   (<= (editor-cursor-x editor)
	   (visual-fragment-logical-end f))))
	   (visual-layout-fragments layout)))
	  |#
	  
	  (frag       (find-fragment-in-row layout cur-vy vx)))


      (when frag
	
	(let ((target-x   (cursor-pixel-x
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor)))
              new-vx
	      new-vy)
	  
	  (let ((segment    (visual-fragment-segment frag)))
	    
	    (when (and segment (typep segment 'math-segment))
	      
	      (let* ((math-offset
		      (- (editor-cursor-x editor)
			 (visual-fragment-logical-start frag)))
		     
		     (new-offset
		      (math-left
		       segment
		       math-offset
		       *atlas*)))
		
		(when new-offset
		  
		  (let ((logical-col
			 (+ (visual-fragment-logical-start frag)
			    new-offset)))
		    
		    (%set-logical-cursor-canonical
		     editor
		     logical-col
		     (editor-cursor-y editor))
		    
		    (return-from move-left t))))))
	
	(if (editor-wrap-mode editor)
	    
	    ;; then
	    ;; VISUAL LEFT (wrap-mode ON, cross visual rows)
	  (progn
            (cond
              ;; normal left within row
              ((> vx 0)
               (setf new-vx (1- vx)
                     new-vy cur-vy))
              ;; at column 0 → go to previous visual row if possible
              ((> cur-vy 0)
               (let* ((prev-vy   (1- cur-vy))
                      (row-frags (gethash prev-vy rows)))
		 (if (and row-frags (> (length row-frags) 0))
                     (let* ((last-frag-index (aref row-frags (1- (length row-frags))))
                            (last-frag       (aref (visual-layout-fragments layout)
                                                   last-frag-index))
                            ;; last visual column inside that fragment
                            (last-col        (1- (visual-fragment-v-col-end last-frag))))
                       (setf new-vy prev-vy
                             new-vx last-col))
                     ;; no fragments → stay where we are
                     (setf new-vy cur-vy
                           new-vx vx))))
              ;; top-left of buffer → stay
              (t
               (setf new-vx vx
                     new-vy cur-vy)))
	    
            (multiple-value-bind (lx ly)
		(visual->logical editor new-vy new-vx)
	      (visual->logical editor new-vy new-vx)
	      ;;(pixel-x->logical editor new-vy target-x)
              ;;(%set-logical-cursor editor lx ly))))
              (%set-logical-cursor-canonical editor lx ly)))
	  
	  ;; else
	  ;; LOGICAL LEFT (wrap-mode OFF)
	  (let* ((buf (editor-buffer editor))
		 (lx  (editor-cursor-x editor))
		 (ly  (editor-cursor-y editor)))
            (cond
              ((> lx 0)
               (%set-logical-cursor-canonical editor (1- lx) ly))
              ((> ly 0)
               (let ((prev-len (%line-length buf (1- ly))))
		 (%set-logical-cursor-canonical editor prev-len (1- ly))))
              (t
               (%set-logical-cursor-canonical editor lx ly))))
	  )
  (setf (editor-cursor-mutation editor) :move-left)
  (%exit-vertical-geometry-if-needed editor))))))

(defun math-right
    (segment offset atlas)

  (let* ((layout
           (math-segment-layout
            segment
            atlas))

         (site
           (math-offset->site
            segment
            offset
            atlas)))

    (when site
      (let ((next-site
             (caret-site-right
              layout
              site)))

        (and next-site
             (math-caret-site-offset next-site))))))

(defun move-right (editor)
  ;;(error "MOVE-RIGHT")
  (format t "~&MOVE-RIGHT CALLED~%")
  
  (multiple-value-bind (vx vy)
          (logical->visual editor
                           (editor-cursor-y editor)
                           (editor-cursor-x editor))

    (let* ((layout     (editor-visual-lines editor))
	  (rows       (visual-layout-rows layout))
          (total-rows (visual-layout-total-rows layout))
	  (cur-vy     (min vy (max 0 (1- total-rows))))

	  #|
	   (frag
	   (find-if
	   (lambda (f)
	   (and (= (visual-fragment-logical-line f)
	   (editor-cursor-y editor))
	   (>= (editor-cursor-x editor)
	   (visual-fragment-logical-start f))
	   (<= (editor-cursor-x editor)
	   (visual-fragment-logical-end f))))
	   (visual-layout-fragments layout)))
	  |#
	  
	  (frag       (find-fragment-in-row layout cur-vy vx)))


      (when frag
	
	(let ((target-x   (cursor-pixel-x
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor)))
              new-vx
	      new-vy)
	  
	  (let ((segment    (visual-fragment-segment frag)))
	    
	    (when (and segment (typep segment 'math-segment))
	      
	      (let* ((math-offset
		      (- (editor-cursor-x editor)
			 (visual-fragment-logical-start frag)))
		     
		     (new-offset
		      (math-right
		       segment
		       math-offset
		       *atlas*)))
		
		(when new-offset
		  
		  (let ((logical-col
			 (+ (visual-fragment-logical-start frag)
			    new-offset)))
		    
		    (%set-logical-cursor-canonical
		     editor
		     logical-col
		     (editor-cursor-y editor))
		    
		    (return-from move-right t))))))
	
	(if (editor-wrap-mode editor)
	    
	    ;; then
	    ;; VISUAL LEFT (wrap-mode ON, cross visual rows)
	  (progn
            (cond
            ;; inside fragment → move right within row
            ((and frag
                  (< vx (visual-fragment-v-col-end frag)))
             (setf new-vx (1+ vx);;(1+ vx)
                   new-vy cur-vy))
            ;; at end of fragment/row → go to first column of next visual row
            ((< cur-vy (1- total-rows))
               (if (and row-frags (> (length row-frags) 0))
                   (setf new-vy next-vy
                         new-vx 0)
                   ;; no fragments → stay
                   (setf new-vy cur-vy
                         new-vx vx)))
            ;; bottom-right of buffer → stay
            (t
             (setf new-vx vx;;(1+ vx)
                   new-vy cur-vy)))
	    
            (multiple-value-bind (lx ly)
		(visual->logical editor new-vy new-vx)
	      (visual->logical editor new-vy new-vx)
	      ;;(pixel-x->logical editor new-vy target-x)
              ;;(%set-logical-cursor editor lx ly))))
              (%set-logical-cursor-canonical editor lx ly)))
	  
	  ;; else
	  ;; LOGICAL LEFT (wrap-mode OFF)
	  (let* ((buf (editor-buffer editor))
		 (lx  (editor-cursor-x editor))
		 (ly  (editor-cursor-y editor)))
            (cond
              ((< lx len)
               (%set-logical-cursor-canonical editor (1+ lx) ly))
              ((< ly (1- (buffer-line-count buf)))
               (let ((prev-len (%line-length buf (1+ ly))))
		 (%set-logical-cursor-canonical editor prev-len (1+ ly))))
              (t
               (%set-logical-cursor-canonical editor lx ly))))
	  )
  (setf (editor-cursor-mutation editor) :move-right)
  (%exit-vertical-geometry-if-needed editor))))))

(defun math-up
    (segment offset atlas)

  (let* ((layout
           (math-segment-layout
            segment
            atlas))

         (site
           (math-offset->site
            segment
            offset
            atlas)))

    (when site
      (let ((next-site
             (caret-site-above
              layout
              site)))

        (and next-site
             (math-caret-site-offset next-site))))))

(defun move-up (editor)

  (format t "~&>>> MOVE-UP CALLED <<<~%")

  (when (math-up editor)
    (return-from move-up nil))
  
  (if (editor-wrap-mode editor)
      
      ;; VISUAL CURSOR MOVEMENT (wrap-mode ON, row-based)
      (multiple-value-bind (vx vy)
          (logical->visual editor
                           (editor-cursor-y editor)
                           (editor-cursor-x editor))
        (let* ((layout     (editor-visual-lines editor))
               (total-rows (visual-layout-total-rows layout))
               (cur-vy     (min vy (max 0 (1- total-rows))))
               (new-vy     (max 0 (1- cur-vy)))
	       (frag
		(find-if
		 (lambda (f)
		   (and (= (visual-fragment-logical-line f)
			   (editor-cursor-y editor))
			(>= (editor-cursor-x editor)
			    (visual-fragment-logical-start f))
			(<= (editor-cursor-x editor)
			    (visual-fragment-logical-end f))))
		 (visual-layout-fragments layout)))
	       (target-x   (cursor-pixel-x
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor)))
	       (target-y   (cursor-pixel-y
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor)))
	       (math-target-y
		   (next-math-caret-y
		    frag
		    *atlas*
		    target-y
		    :up)))

	      (format t
		      "~&MATH TARGET Y: ~S~%"
		      math-target-y)

	      (when math-target-y
		(setf target-y math-target-y))

          (setf new-vy (min new-vy (1- total-rows)))
          (multiple-value-bind (lx ly)
              ;;(visual->logical editor new-vy vx)
	      (pixel-y->logical editor new-vy target-y target-x)
            ;;(%set-logical-cursor editor lx ly))))
            (%set-logical-cursor-canonical editor lx ly))))
      
      ;; LOGICAL MOVEMENT (wrap-mode OFF)
      (let* ((buf (editor-buffer editor))
             (lx  (editor-cursor-x editor))
             (ly  (editor-cursor-y editor)))
        (if (> ly 0)
            (let* ((prev-len (%line-length buf (1- ly)))
                   (new-x   (min lx prev-len)))
              ;;(%set-logical-cursor editor new-x (1- ly)))
              (%set-logical-cursor-canonical editor new-x (1- ly)))
            ;;(%set-logical-cursor editor lx ly))))
            (%set-logical-cursor-canonical editor lx ly))))

  (setf (editor-cursor-mutation editor) :move-up)
  (%exit-vertical-geometry-if-needed editor))

(defun math-down
    (segment offset atlas)

  (let* ((layout
           (math-segment-layout
            segment
            atlas))

         (site
           (math-offset->site
            segment
            offset
            atlas)))

    (when site
      (let ((next-site
             (caret-site-below
              layout
              site)))

        (and next-site
             (math-caret-site-offset next-site))))))

(defun move-down (editor)

  (format t "~&>>> MOVE-DOWN CALLED <<<~%")

  (when (math-down editor)
    (return-from move-down nil))
  
  (if (editor-wrap-mode editor)

      ;; VISUAL CURSOR MOVEMENT (wrap-mode ON, row-based)
      (multiple-value-bind (vx vy)
          (logical->visual editor
                           (editor-cursor-y editor)
                           (editor-cursor-x editor))
        (let* ((layout     (editor-visual-lines editor))
               (total-rows (visual-layout-total-rows layout))
               (cur-vy     (min vy (max 0 (1- total-rows))))
               (new-vy     (min (1+ cur-vy) (1- total-rows)))
	       (target-x
		           (cursor-pixel-x
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor)))
	       (target-y   (cursor-pixel-y
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor))))
	  
          (multiple-value-bind (lx ly)
              ;;(visual->logical editor new-vy vx)
	      ;;(visual->logical editor new-vy vx)
	      (pixel-y->logical editor new-vy (1+ target-y) target-x)
            ;;(%set-logical-cursor editor lx ly))))
            (%set-logical-cursor-canonical editor lx ly))))
      ;; LOGICAL MOVEMENT (wrap-mode OFF)
      (let* ((buf    (editor-buffer editor))
             (lx     (editor-cursor-x editor))
             (ly     (editor-cursor-y editor))
             (nlines (buffer-line-count buf)))
        (if (< ly (1- nlines))
            (let* ((next-len (%line-length buf (1+ ly)))
                   (new-x   (min lx next-len)))
              ;;(%set-logical-cursor editor new-x (1+ ly)))
              (%set-logical-cursor-canonical editor new-x (1+ ly)))
            ;;(%set-logical-cursor editor lx ly))))
            (%set-logical-cursor-canonical editor lx ly))))

  (setf (editor-cursor-mutation editor) :move-down)
  (%exit-vertical-geometry-if-needed editor))
