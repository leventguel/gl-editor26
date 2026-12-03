(defpackage :gl-editor.core.state-dependents.display-map
  (:use :cl)
  (:export
   :+projection-identity+
   :display-map
   :make-display-map
   :display-map-line
   :display-map-revision
   :display-map-source-hash
   :display-map-entries
   :source-position
   :make-source-position
   :source-position-line
   :source-position-offset
   :display-map-entry
   :make-display-map-entry
   :display-map-entry-source-start
   :display-map-entry-source-end
   :display-map-entry-source-position-start
   :display-map-entry-source-position-end
   :display-map-entry-logical-start
   :display-map-entry-logical-end
   :display-map-entry-ast-node
   :display-map-entry-display-start
   :display-map-entry-display-end
   :display-map-entry-segment
   :display-map-entry-kind
   :display-map-entry-parent
   :display-map-entry-children
   :display-map-entry-payload
   :display-map-entry-projection-kind
   :display-map-entry-sequence
   :cursor-key
   :make-cursor-key
   :cursor-key-logical-pos
   :cursor-key-source-pos
   :cursor-key=
   :cursor-key<
   :cursor-key>
   :project-range
   :entry-by-source
   :entry-by-logical
   :entry-by-display
   :entry-by-ast-node
   :source->logical
   :logical->source
   :logical->display
   :display->logical
   :source->display
   :display->source
   :identity-projection-p
   :validate-display-map-entry
   :dump-display-map-entry
   :source-inside-p
   :validate-roundtrip
   :make-identity-map-entry))

(in-package :gl-editor.core.state-dependents.display-map)

;; Display map entries are the authoritative projection layer
;; between source coordinates and rendered coordinates.
;;
;; source -> logical -> display
;;
;; Future uses:
;; - math rendering
;; - evaluation
;; - folding
;; - pretty-printing
;; - cursor placement
;; - selections
;; - hit-testing

;; Invariants
;; source-start <= source-end
;; logical-start <= logical-end
;; display-start <= display-end
;; identity projection:
;; (source-end - source-start)
;; = (logical-end - logical-start)
;; = (display-end - display-start)

(defparameter +projection-identity+ :identity)

(defstruct display-map
  line
  revision
  source-hash
  entries)

(defstruct source-position
  line
  offset)

;; source-start/end
;;   Fast line-local offsets.
;;
;; source-position-start/end
;;   Full document positions.
;;
;; For single-line entries these represent the
;; same location at different levels of detail.

(defstruct display-map-entry

  source-start
  source-end

  source-position-start
  source-position-end
  
  logical-start
  logical-end

  ast-node

  display-start
  display-end
  
  segment
  kind
  
  parent
  children

  payload
  (projection-kind +projection-identity+))

(defstruct cursor-key
  logical-pos
  source-pos)

(defun cursor-key= (a b)
  (and (= (cursor-key-logical-pos a)
          (cursor-key-logical-pos b))
       (= (cursor-key-source-pos a)
          (cursor-key-source-pos b))))

(defun cursor-key< (a b)
  (or (< (cursor-key-logical-pos a)
         (cursor-key-logical-pos b))
      (and (= (cursor-key-logical-pos a)
              (cursor-key-logical-pos b))
           (< (cursor-key-source-pos a)
              (cursor-key-source-pos b)))))

(defun cursor-key> (a b)
  (or (> (cursor-key-logical-pos a)
         (cursor-key-logical-pos b))
      (and (= (cursor-key-logical-pos a)
              (cursor-key-logical-pos b))
           (> (cursor-key-source-pos a)
              (cursor-key-source-pos b)))))

(defun display-map-entry-sequence (thing)
  (typecase thing
    (display-map
     (display-map-entries thing))

    ((or vector list)
     thing)

    (t
     (error "Not a display map or sequence: ~S"
            thing))))

(defun project-range
    (value
     source-start
     source-end
     target-start
     target-end)

  (cond

    ((= source-start source-end)
     target-start)

    (t
     (round
      (+ target-start
         (* (/ (- value source-start)
               (- source-end source-start))
            (- target-end target-start)))))))


#+(or)
(defun entry-by-source (maps source-offset)
  (find-if (lambda (entry)
             (and (<= (display-map-entry-source-start entry)
                      source-offset)
                  (<= source-offset
                      (display-map-entry-source-end entry))))
           maps))

(defun entry-by-source (maps source-offset)
  (find-if
   (lambda (entry)
     (and (<= (display-map-entry-source-start entry)
              source-offset)
          (<= source-offset
              (display-map-entry-source-end entry))))
   (display-map-entry-sequence maps)))

#+(or)
(defun entry-by-logical (maps logical-offset)
  (find-if (lambda (entry)
             (and (<= (display-map-entry-logical-start entry)
                      logical-offset)
                  (<= logical-offset
                      (display-map-entry-logical-end entry))))
           maps))

(defun entry-by-logical (maps logical-offset)
  (find-if
   (lambda (entry)
     (and (<= (display-map-entry-logical-start entry)
              logical-offset)
          (<= logical-offset
              (display-map-entry-logical-end entry))))
   (display-map-entry-sequence maps)))

#+(or)
(defun entry-by-display (maps display-offset)
  (find-if (lambda (entry)
             (and (<= (display-map-entry-display-start entry)
                      display-offset)
                  (<= display-offset
                      (display-map-entry-display-end entry))))
           maps))

(defun entry-by-display (maps display-offset)
  (find-if
   (lambda (entry)
     (and (<= (display-map-entry-display-start entry)
              display-offset)
          (<= display-offset
              (display-map-entry-display-end entry))))
   (display-map-entry-sequence maps)))

#+(or)
(defun entry-by-ast-node (maps ast-node)
  (find ast-node
        maps
        :key #'display-map-entry-ast-node
        :test #'eq))

(defun entry-by-ast-node (maps ast-node)
  (find ast-node
        (display-map-entry-sequence maps)
        :key #'display-map-entry-ast-node
        :test #'eq))

(defun source->logical (maps source-offset)
  (let ((entry (entry-by-source maps source-offset)))

    (when entry
      
      (case (display-map-entry-projection-kind entry)

      (:identity

	 (let* ((source-start
		 (display-map-entry-source-start entry))
		(logical-start
		 (display-map-entry-logical-start entry))
		(delta
		 (- source-offset source-start)))
	   
           (+ logical-start delta)))

      #|
      (:collapsed

       (project-range
	source-offset
	(display-map-entry-source-start entry)
	(display-map-entry-source-end entry)
	(display-map-entry-logical-start entry)
	(display-map-entry-logical-end entry)))
      |#
      
      (:collapsed
       (display-map-entry-logical-end entry))
      
      (otherwise
          (error "Unsupported projection kind: ~A"
          (display-map-entry-projection-kind entry)))))))

(defun logical->source (maps logical-offset)
  (let ((entry (entry-by-logical maps logical-offset)))

    (when entry
      
    (case (display-map-entry-projection-kind entry)

      (:identity

	(let* ((logical-start
		(display-map-entry-logical-start entry))
               (source-start
		(display-map-entry-source-start entry))
               (delta
		(- logical-offset logical-start)))
	  
          (+ source-start delta)))
      
      (:collapsed

	(let* ((logical-start
		(display-map-entry-logical-start entry))
               (source-start
		(display-map-entry-source-start entry))
               (delta
		(- logical-offset logical-start)))
	  
          (+ source-start delta)))
      
      (otherwise
          (error "Unsupported projection kind: ~A"
          (display-map-entry-projection-kind entry)))))))

(defun logical->display (maps logical-offset)
  (let ((entry (entry-by-logical maps logical-offset)))

    (when entry
      
    (case (display-map-entry-projection-kind entry)

      (:identity

	 (let* ((logical-start
		 (display-map-entry-logical-start entry))
		(display-start
		 (display-map-entry-display-start entry))
		(delta
		 (- logical-offset logical-start)))
	   
           (+ display-start delta)))

      (:collapsed
       (progn
	 (format t "~&COLLAPSED source->logical entry=~S~%"
		 entry)
	 (display-map-entry-logical-end entry)

	 #|
	 (let* ((logical-start
		 (display-map-entry-logical-start entry))
		(display-start
		 (display-map-entry-display-start entry))
		(delta
		 (- logical-offset logical-start)))
	   
           (+ display-start delta))
	 |#
	 ))
      
      (otherwise
       (error "Unsupported projection kind: ~A"
              (display-map-entry-projection-kind entry)))))))

(defun display->logical (maps display-offset)
  (let ((entry (entry-by-display maps display-offset)))

    (when entry
      
      (case (display-map-entry-projection-kind entry)
      
      (:identity

	 (let* ((display-start
		 (display-map-entry-display-start entry))
		(logical-start
		 (display-map-entry-logical-start entry))
		(delta
		 (- display-offset display-start)))
	   
           (+ logical-start delta)))

      (otherwise
       (error "Unsupported projection kind: ~A"
              (display-map-entry-projection-kind entry)))))))

(defun source->display (maps source-offset)
  (let ((logical
         (source->logical maps source-offset)))
    (when logical
      (logical->display maps logical))))


(defun display->source (maps display-offset)
  (let ((logical
         (display->logical maps display-offset)))
    (when logical
      (logical->source maps logical))))

(defun identity-projection-p (entry)
  (eq (display-map-entry-projection-kind entry)
      :identity))

(defun validate-display-map-entry (entry)
  (assert (<= (display-map-entry-source-start entry)
              (display-map-entry-source-end entry)))

  (assert (<= (display-map-entry-logical-start entry)
              (display-map-entry-logical-end entry)))

  (assert (<= (display-map-entry-display-start entry)
              (display-map-entry-display-end entry)))

  t)

(defun dump-display-map-entry (entry)
  (format t
          "~&MAP ~A proj-kind=~A source=[~A,~A] logical=[~A,~A] display=[~A,~A]~%"
          (display-map-entry-kind entry)
	  (display-map-entry-projection-kind entry)
          (display-map-entry-source-start entry)
          (display-map-entry-source-end entry)
          (display-map-entry-logical-start entry)
          (display-map-entry-logical-end entry)
          (display-map-entry-display-start entry)
          (display-map-entry-display-end entry)))

(defun source-inside-p (entry offset)
  (and (<= (display-map-entry-source-start entry)
           offset)
       (<= offset
           (display-map-entry-source-end entry))))

(defun validate-roundtrip (maps offset)
  (let ((result
         (display->source
          maps
          (source->display maps offset))))

    (format t "~&ROUNDTRIP ~A -> ~A~%"
            offset
            result)

    (= offset result)))

(defun make-identity-map-entry
    (start end &key segment kind)

  (make-display-map-entry
   :source-start start
   :source-end end

   :logical-start start
   :logical-end end

   :display-start start
   :display-end end

   :segment segment
   :kind kind

   :projection-kind
   +projection-identity+))
