(defpackage :gl-editor.render.math-box
  (:use :cl
        :gl
        :cffi
	:gl-editor.core.config
        :gl-editor.core.gl-init
        :gl-editor.fonts.glyph-atlas
        :gl-editor.core.math-engine.math-placement)
  (:import-from :gl-editor.core.transform
                :apply-transform)
  (:import-from :gl-editor.core.gl-init
                :*shader-program* :*vao* :*vbo*)
  (:export :draw-math-box))


(in-package :gl-editor.render.math-box)


(defun draw-debug-outline (box wx wy w h)
  (let ((kind  (math-box-kind box)))
    
    (gl:uniformi
     (gl:get-uniform-location *shader-program* "uUseSolid")
     1)
    
    ;; bright red
    (if (eq kind :rect)
	(gl:uniformf
	 (gl:get-uniform-location *shader-program* "uColor")
	 0.0 1.0 0.0 1.0)
	(gl:uniformf
	 (gl:get-uniform-location *shader-program* "uColor")
	 1.0 0.0 0.0 1.0))

    
    (let* ((verts
            (make-array
             16
             :element-type 'single-float
             :initial-contents
             (list
              (float wx)       (float wy)       0.0 0.0
              (float (+ wx w)) (float wy)       0.0 0.0
              (float (+ wx w)) (float (+ wy h)) 0.0 0.0
              (float wx)       (float (+ wy h)) 0.0 0.0)))
	   
           (ptr
            (cffi:foreign-alloc
             :float
             :count 16)))
      
      (unwind-protect
           (progn
             (dotimes (i 16)
               (setf (cffi:mem-aref ptr :float i)
                     (aref verts i)))
	     
             (gl:bind-buffer :array-buffer *vbo*)

             (%gl:buffer-data
              :array-buffer
              (* 16 4)
              ptr
              :static-draw)

             (gl:bind-vertex-array *vao*)

             ;; outline instead of filled quad
             (gl:draw-arrays :line-loop 0 4))

	(cffi:foreign-free ptr)))))

(defun draw-math-box (box transform atlas color)
  (let* ((x (math-box-x box))
         (y (math-box-y box))
         (w (math-box-width box))
         (h (math-box-height box))
         (kind (math-box-kind box)))

    (multiple-value-bind (wx wy)
        (apply-transform transform x y)

      #|
      (format t
              "~&BOX ~S local=(~A ~A) world=(~A ~A) w=~A h=~A~%"
              (math-box-char box)
              x y
              wx wy
              w h)
      |#
      #|
      (when *show-math-debug*
	(format t
		"~&DEBUG BOX (~A ~A ~A ~A)~%"
		wx wy w h))
      |#
      (when *show-math-debug*
	(draw-debug-outline box wx wy w h))
      
      ;; ------------------------------------------------------------
      ;; Shader
      ;; ------------------------------------------------------------

      (gl:use-program *shader-program*)

      (destructuring-bind (r g b a) color
        (gl:uniformf
         (gl:get-uniform-location *shader-program* "uColor")
         r g b a))


      ;; ------------------------------------------------------------
      ;; Solid rectangle
      ;; ------------------------------------------------------------

      (when (eq kind :rect)

        ;; Tell the shader not to sample the glyph atlas.
        (gl:uniformi
         (gl:get-uniform-location *shader-program* "uUseSolid")
         1)

        (let* ((verts
                (make-array
                 16
                 :element-type 'single-float
                 :initial-contents
                 (list
                  ;; x       y       u v
                  (float wx)       (float wy)       0.0 0.0
                  (float (+ wx w)) (float wy)       0.0 0.0
                  (float (+ wx w)) (float (+ wy h)) 0.0 0.0
                  (float wx)       (float (+ wy h)) 0.0 0.0)))

               (ptr
                (cffi:foreign-alloc
                 :float
                 :count 16)))

          (unwind-protect

               (progn
                 ;; Lisp array -> foreign memory
                 (dotimes (i 16)
                   (setf (cffi:mem-aref ptr :float i)
                         (aref verts i)))

                 ;; Upload
                 (gl:bind-buffer :array-buffer *vbo*)

                 (%gl:buffer-data
                  :array-buffer
                  (* 16 4)
                  ptr
                  :static-draw)

		 #|
                 (format t "~&VERTS: ~S~%" verts)
		 |#
                 ;; Draw
                 (gl:bind-vertex-array *vao*)

                 (gl:draw-arrays :triangle-fan 0 4))

            (cffi:foreign-free ptr))))

      ;; ------------------------------------------------------------
      ;; Glyph
      ;; ------------------------------------------------------------

      (when (eq kind :glyph)

        ;; Use the glyph atlas.
        (gl:active-texture :texture0)
        (gl:bind-texture
         :texture-2d
         (glyph-atlas-texture-id atlas))


        ;; Tell the shader to sample the glyph atlas.
        ;;(format t "~&DRAW RECT TEST~%")
        (gl:uniformi
         (gl:get-uniform-location *shader-program* "uUseSolid")
         0)

        (let* ((g
                (glyph-atlas-get-glyph
                 atlas
                 (math-box-char box)))

               (u0 (glyph-u0 g))
               (v0 (glyph-v0 g))
               (u1 (glyph-u1 g))
               (v1 (glyph-v1 g))

               (verts
                (make-array
                 16
                 :element-type 'single-float
                 :initial-contents
                 (list
                  ;; x       y       u       v
                  (float wx)       (float wy)        (float u0) (float v0)
                  (float (+ wx w)) (float wy)        (float u1) (float v0)
                  (float (+ wx w)) (float (+ wy h)) (float u1) (float v1)
                  (float wx)       (float (+ wy h)) (float u0) (float v1))))

               (ptr
                (cffi:foreign-alloc
                 :float
                 :count 16)))

          (unwind-protect

               (progn
                 ;; Lisp array -> foreign memory
                 (dotimes (i 16)
                   (setf (cffi:mem-aref ptr :float i)
                         (aref verts i)))

                 ;; Upload
                 (gl:bind-buffer :array-buffer *vbo*)

                 (%gl:buffer-data
                  :array-buffer
                  (* 16 4)
                  ptr
                  :static-draw)
		 #|
                 (format t
                         "~&DRAW GLYPH ~S tex=~A u0=~A v0=~A u1=~A v1=~A~%"
                         (math-box-char box)
                         (glyph-atlas-texture-id atlas)
                         u0 v0 u1 v1)

                 (format t "~&VERTS: ~S~%" verts)
		 |#
		 
                 ;; Draw
                 (gl:bind-vertex-array *vao*)

                 (gl:draw-arrays :triangle-fan 0 4))

            (cffi:foreign-free ptr))))

      ;; ------------------------------------------------------------
      ;; Unknown box kind
      ;; ------------------------------------------------------------

      (unless (member kind '(:glyph :rect))
        (error "Unknown math box kind: ~S" kind)))))
