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
	   )
      
      (when frag
	
	(let ((segment (visual-fragment-segment frag)))
	  
	  (when (and segment (typep segment 'math-segment))
	    
	    (let* ((math-offset
                    (- (editor-cursor-x editor)
                       (visual-fragment-logical-start frag)))
		   
                   (new-offset
                    (math-up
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
		  
                  (return-from move-up t))))))
	
	  (if (editor-wrap-mode editor)

		(let* ((target-x   (cursor-pixel-x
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

		  #|
		  (format t
			  "~&MATH TARGET Y: ~S~%"
			  math-target-y)
		  
		  (when math-target-y
		    (setf target-y math-target-y))
		  |#
		  
		  (setf new-vy (min new-vy (1- total-rows)))
		  (multiple-value-bind (lx ly)
		      (visual->logical editor new-vy vx)
		    ;;(pixel-y->logical editor new-vy target-y target-x)
		    ;;(%set-logical-cursor editor lx ly))))
		    (%set-logical-cursor-canonical editor lx ly)))
	      
	      ;;then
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
		    (%set-logical-cursor-canonical editor lx ly)))
	      )
	  
	  (setf (editor-cursor-mutation editor) :move-up)
	  (%exit-vertical-geometry-if-needed editor)))))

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

  ;; VISUAL CURSOR MOVEMENT (wrap-mode ON, row-based)
  (multiple-value-bind (vx vy)
      (logical->visual editor
                       (editor-cursor-y editor)
                       (editor-cursor-x editor))

    (let* ((layout     (editor-visual-lines editor))
           (total-rows (visual-layout-total-rows layout))
           (cur-vy     (min vy (max 0 (1- total-rows))))
           (new-vy     (min (1+ cur-vy) (1- total-rows)))
	   (frag
	    (find-if
	     (lambda (f)
	       (and (= (visual-fragment-logical-line f)
		       (editor-cursor-y editor))
		    (>= (editor-cursor-x editor)
			(visual-fragment-logical-start f))
		    (<= (editor-cursor-x editor)
			(visual-fragment-logical-end f))))
		 (visual-layout-fragments layout))))
      
      (when frag
	
	  (let ((segment (visual-fragment-segment frag)))
		
		(when (and segment (typep segment 'math-segment))
		  
		  (let* ((math-offset
			  (- (editor-cursor-x editor)
                             (visual-fragment-logical-start frag)))
			 
			 (new-offset
			  (math-down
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
			
			(return-from move-down t))))))
	      
	      (if (editor-wrap-mode editor)
		  
		  (let ((target-x (cursor-pixel-x
				   editor
				   (editor-cursor-y editor)
				   (editor-cursor-x editor)))
			(target-y (cursor-pixel-y
				   editor
				   (editor-cursor-y editor)
				   (editor-cursor-x editor))))
		    
		    (multiple-value-bind (lx ly)
			;;(visual->logical editor new-vy vx)
			(visual->logical editor new-vy vx)
			;;(pixel-y->logical editor new-vy (1+ target-y) target-x)
		      ;;(%set-logical-cursor editor lx ly))))
		      (%set-logical-cursor-canonical editor lx ly)))

		  ;; then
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
			(%set-logical-cursor-canonical editor lx ly)))
		  )
	      
	      (setf (editor-cursor-mutation editor) :move-down)
	      (%exit-vertical-geometry-if-needed editor)))))
