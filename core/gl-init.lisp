(defpackage :gl-editor.core.gl-init
  (:use :cl)
  (:import-from :gl
                :create-shader
                :shader-source
                :compile-shader
                :create-program
                :attach-shader
                :link-program
                :use-program
                :get-uniform-location
                ;;    :uniform-matrix-3fv
                :uniform-matrix-4fv
                :gen-vertex-array
                :gen-buffer
                :bind-vertex-array
                :bind-buffer
                :enable-vertex-attrib-array
                :vertex-attrib-pointer)
  (:export :init-gl :*shader-program* :set-ortho-projection :*vao* :*vbo*))

(in-package :gl-editor.core.gl-init)

(defparameter *shader-program* nil)
(defparameter *proj-location* nil)
(defparameter *vao* 0)
(defparameter *vbo* 0)

(defun gl-editor-compile-shader (source type)
  (let ((shader (gl:create-shader type)))
    (gl:shader-source shader source)
    (gl:compile-shader shader)
    shader))

(defun gl-editor-link-program (vs fs)
  (let ((prog (gl:create-program)))
    (gl:attach-shader prog vs)
    (gl:attach-shader prog fs)
    (gl:link-program prog)
    prog))

(defun init-gl ()
  (gl:enable :blend)
  (gl:blend-func :src-alpha :one-minus-src-alpha)

  (let* ((vs-src "
#version 330 core
layout (location = 0) in vec2 aPos;
layout (location = 1) in vec2 aUV;
/* previously we were using mat3 here */
uniform mat4 uProj;
out vec2 vUV;
void main() {
  /* vec3 p = uProj * vec3(aPos, 1.0); */
        /* old code used a p.xy instead of aPos here */
  gl_Position = uProj * vec4(aPos, 0.0, 1.0);
  vUV = aUV;
}")
         (fs-src "
#version 330 core
in vec2 vUV;
out vec4 FragColor;

uniform sampler2D uTex;
uniform vec4 uColor;
uniform float uEdge;
uniform bool uUseSolid;   // NEW

void main()
{
    if (uUseSolid) {
        // solid rectangle (cursor, selection, etc.)
        FragColor = uColor;
    } else {
        float dist = texture(uTex, vUV).r;
        float alpha = smoothstep(0.5 - uEdge, 0.5 + uEdge, dist);
        FragColor = vec4(uColor.rgb, uColor.a * alpha);
    }
}")
         (vs (gl-editor-compile-shader vs-src :vertex-shader))
         (fs (gl-editor-compile-shader fs-src :fragment-shader)))

    (setf *shader-program* (gl-editor-link-program vs fs))
    (gl:use-program *shader-program*)

    (setf *proj-location* (gl:get-uniform-location *shader-program* "uProj"))
    ;; for debugging
    ;;(format t "uProj location: ~A~%" *proj-location*)
    ;;(force-output)

    ;; VAO + VBO
    (setf *vao* (gl:gen-vertex-array))
    (setf *vbo* (gl:gen-buffer))

    (gl:bind-vertex-array *vao*)
    (gl:bind-buffer :array-buffer *vbo*)

    ;; Position attribute (location = 0)
    ;; stride = 4 floats per vertex (pos.xy + uv.xy)
    (gl:enable-vertex-attrib-array 0)
    (gl:vertex-attrib-pointer 0 2 :float nil (* 4 4) 0)

    ;; UV attribute (location = 1)
    (gl:enable-vertex-attrib-array 1)
    (gl:vertex-attrib-pointer 1 2 :float nil (* 4 4) (* 2 4))))

;;(defun set-ortho-projection-ndc (w h)
;;  (let ((m (make-array 9 :element-type 'single-float
;;                       :initial-contents
;;                       (list (/ 2.0 w) 0.0 -1.0
;;                             0.0 (/ -2.0 h) 1.0
;;                             0.0 0.0 1.0))))
;;    (gl:use-program *shader-program*)
;;    (gl:uniform-matrix-3fv *proj-location* m)))

(defun set-ortho-projection (w h)
  (let ((m (make-array 16 :element-type 'single-float
                       :initial-contents
                       (list
                        (/ 2.0 w) 0.0 0.0 -1.0
                        0.0 (/ -2.0 h) 0.0 1.0
                        0.0 0.0 -1.0 0.0
                        0.0 0.0 0.0 1.0))))
    (gl:use-program *shader-program*)
    (gl:uniform-matrix-4fv *proj-location* m t)))

;;(defun set-ortho-projection (w h)
;;  ;; Column-major order for OpenGL
;;  (let ((m (make-array 16 :element-type 'single-float
;;                       :initial-contents
;;                       (list
;;                        ;; column 0
;;                        (/ 2.0 w)  0.0        0.0  0.0
;;                        ;; column 1
;;                        0.0        (/ -2.0 h) 0.0  0.0
;;                        ;; column 2
;;                        0.0        0.0       -1.0  0.0
;;                        ;; column 3
;;                        -1.0       1.0        0.0  1.0))))
;;    (gl:use-program *shader-program*)
;;    (gl:uniform-matrix-4fv *proj-location* m nil)))
