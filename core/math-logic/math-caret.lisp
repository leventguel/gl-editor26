(defpackage :gl-editor.core.math-logic.math-caret
  (:use :cl)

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
		
		:math-segment
		:math-segment-source
		:math-segment-entry-boundary
		:math-segment-ast
		:math-segment-exit-boundary
		:math-segment-caret

		)

  (:import-from :gl-editor.core.math-engine.caret-sites
		:math-caret
		:make-math-caret
		:math-caret-node
		:math-caret-kind
		:math-caret-offset
		:math-caret-source-position
		:math-caret-boundary
		:math-caret-pixel-x
		:math-caret-pixel-y
		
		:math-caret-site
		:make-math-caret-site
		:math-caret-site-offset
		:math-caret-site-pixel-x
		:math-caret-site-pixel-y
		:math-caret-site-region
		:math-caret-site-left
		:math-caret-site-right
		:math-caret-site-up
		:math-caret-site-down
		)
    
  (:import-from :gl-editor.core.math-engine.math-placement
		:make-math-layout
		:math-layout-width
		:math-layout-ascent
		:math-layout-descent
		:math-layout-boxes
		:math-layout-boundaries
		:math-layout-anchors
		:math-layout-caret-sites
		)


  (:import-from :gl-editor.core.math-logic.math-lines
		:ensure-math-segment
		:safe-math-layout
		:measure-math-segment-width
		:lookup-math-caret-site
		)

  (:export
   #:math-segment-layout
   #:math-offset->site
   #:math-left-boundary
   #:math-right-boundary
   #:math-offset->pixel-x
   #:math-offset->pixel-y
   #:pixel->math-offset
   #:math-caret-y-positions
   #:next-math-caret-y
   #:caret-site-left
   #:caret-site-right
   #:caret-site-above
   #:caret-site-below
   #:find-nearest-site-in-region
   ))

(in-package :gl-editor.core.math-logic.math-caret)

(defun math-segment-layout (segment atlas)
  (ensure-math-segment segment)

  (safe-math-layout
   (math-segment-ast segment)
   atlas))

(defun math-offset->site
    (segment math-offset atlas)

  (let ((layout
          (math-segment-layout
           segment
           atlas)))

    (lookup-math-caret-site
     layout
     math-offset)))

(defun layout-offset->site (layout math-offset)
  "I already have a layout,
   don't rebuild one."
  
  (lookup-math-caret-site
   layout
   math-offset))

(defun math-left-boundary (layout)
  (find :entry
        (math-layout-boundaries layout)
        :key #'segment-boundary-boundary-kind))

(defun math-right-boundary (layout)
  (find :exit
        (math-layout-boundaries layout)
        :key #'segment-boundary-boundary-kind))

(defun math-offset->pixel-x
    (segment math-offset atlas)

  (let ((site
         (layout-offset->site
          segment
          math-offset)))

    (if site
        (math-caret-site-pixel-x site)
        0)))

(defun math-offset->pixel-y
    (segment math-offset atlas)

  (let ((site
         (layout-offset->site
          segment
          math-offset)))

    (if site
        (math-caret-site-pixel-y site)
        0)))

(defun pixel->math-offset
    (segment x y atlas)

  (let* ((layout
           (math-segment-layout
            segment
            atlas))

         (sites
           (math-layout-caret-sites layout))

         (site
           (when sites
             (reduce
              (lambda (a b)

                (let ((da
                        (+ (abs (- (math-caret-site-pixel-x a)
                                   x))
                           (abs (- (math-caret-site-pixel-y a)
                                   y))))

                      (db
                        (+ (abs (- (math-caret-site-pixel-x b)
                                   x))
                           (abs (- (math-caret-site-pixel-y b)
                                   y)))))

                  (if (< da db)
                      a
                      b)))

              sites))))

    (if site
        (math-caret-site-offset site)
        0)))

(defun math-caret-y-positions (segment atlas)
  (let* ((segment (ensure-math-segment segment))
         (layout
           (math-segment-layout
            segment
            atlas)))
    (remove-duplicates
     (mapcar #'math-caret-site-pixel-y
             (math-layout-caret-sites layout))
     :test #'=)))

(defun next-math-caret-y (segment atlas current-y direction)
  (let ((ys
          (math-caret-y-positions
           segment
           atlas)))
    (if (eq direction :up)
        (find-if
         (lambda (y)
           (< y current-y))
         (sort (copy-seq ys) #'<)
         :from-end t)
        (find-if
         (lambda (y)
           (> y current-y))
         (sort (copy-seq ys) #'<)))))


#+(or)
(defun caret-site-left (layout site)
  (find-nearest-site-in-region
   layout
   site
   (math-caret-site-region site)
   :direction :left))

#+(or)
(defun caret-site-left (layout site)
  (let ((offset (math-caret-site-offset site)))
    (when (>= offset 0)
      (find-if
       (lambda (candidate)
         (= (math-caret-site-offset candidate)
            (1- offset)))
       (math-layout-caret-sites layout)))))

#+(or)
(defun caret-site-left (layout site)

  (let ((offset
         (math-caret-site-offset site)))

    (format t "~&CARET-SITE-LEFT offset=~A~%" offset)
    
    (when (= offset 0)
	(progn
	  (format t "~&RETURNING ENTRY BOUNDARY~%")
          (math-left-boundary layout)))

    (find-if
     (lambda (candidate)
       (= (math-caret-site-offset candidate)
          (1- offset)))
     (math-layout-caret-sites layout))))

(defun caret-site-left (layout site)
  (let ((offset (math-caret-site-offset site)))
    (if (= offset 0)
        (return-from caret-site-left
          (math-left-boundary layout))
        (find-if
         (lambda (candidate)
           (= (math-caret-site-offset candidate)
              (1- offset)))
         (math-layout-caret-sites layout)))))

#+(or)
(defun caret-site-right (layout site)
  (find-nearest-site-in-region
   layout
   site
   (math-caret-site-region site)
   :direction :right))

#+(or)
(defun caret-site-right (layout site)
  (let ((offset (math-caret-site-offset site)))
    (find-if
     (lambda (candidate)
       (= (math-caret-site-offset candidate)
          (1+ offset)))
     (math-layout-caret-sites layout))))

#+(or)
(defun caret-site-right (layout site)

  (let* ((offset (math-caret-site-offset site))
         (max-offset
           (apply #'max
                  (mapcar #'math-caret-site-offset
                          (math-layout-caret-sites layout)))))

    (format t "~&CARET-SITE-RIGHT offset=~A~%" offset)
    
    (when (= offset max-offset)
      (progn
	(format t "~&RETURNING EXIT BOUNDARY~%")
        (math-right-boundary layout)))
    
    (find-if
     (lambda (candidate)
       (= (math-caret-site-offset candidate)
          (1+ offset)))
     (math-layout-caret-sites layout))))

(defun caret-site-right (layout site)
  (let* ((offset (math-caret-site-offset site))
         (sites (math-layout-caret-sites layout))
         (max-offset
           (apply #'max
                  (mapcar #'math-caret-site-offset sites))))
    (if (= offset max-offset)
        (return-from caret-site-right
          (math-right-boundary layout))
        (find-if
         (lambda (candidate)
           (= (math-caret-site-offset candidate)
              (1+ offset)))
         sites))))

(defun caret-site-above (layout site)

  (case (math-caret-site-region site)

    (:denominator

      (find-nearest-site-in-region
       layout
       site
       :numerator))

    (:numerator
      nil)

    (otherwise
     nil)))

(defun caret-site-below (layout site)

  (case (math-caret-site-region site)

    (:numerator

      (find-nearest-site-in-region
       layout
       site
       :denominator))

    (:denominator
      nil)

    (otherwise
      nil)))

(defun find-nearest-site-in-region
    (layout site target-region
            &key direction)

  (let ((x (math-caret-site-pixel-x site)))

    (car
     (sort
      (remove-if-not
       (lambda (candidate)

         (and
          (eq (math-caret-site-region candidate)
              target-region)

          (case direction
            (:left
             (< (math-caret-site-pixel-x candidate)
                x))

            (:right
             (> (math-caret-site-pixel-x candidate)
                x))

            (otherwise
             t))))

       (math-layout-caret-sites layout))

      #'<

      :key
      (lambda (candidate)
        (abs
         (- (math-caret-site-pixel-x candidate)
            x)))))))
