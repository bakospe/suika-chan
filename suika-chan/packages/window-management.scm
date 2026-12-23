(define-module (suika-chan packages window-management)
  #:use-module (gnu packages lisp)
  #:use-module (gnu packages lisp-xyz)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix build-system trivial)
  #:use-module ((guix licenses) #:prefix license:))
(define-public wmutils
  (package
    (name "wmutils")
    (version "0.0.1")
    (source (origin
      (method git-fetch)
      (uri (git-reference
        (url "https://github.com/bakospe/wmutils")
        (commit version)))
      (file-name (git-file-name name version))
      (sha256 (base32 "0k9xiqapf38b0jw166dzr6zlyk0hv93d5py3jyln6bf4ai9v0mrh"))))
    (build-system trivial-build-system)
    (arguments (list
      #:modules '((guix build utils))
      #:builder #~(begin
        (use-modules (guix build utils))
        (let* (
          (source (assoc-ref %build-inputs "source"))
          (out (assoc-ref %outputs "out"))
          (target (string-append out "/bin"))
          (sbcl (assoc-ref %build-inputs "sbcl")))
          (mkdir-p target)
          (for-each
            (lambda (name)
              (let ((dest (string-append target "/" name)))
                (copy-file (string-append source "/src/" name ".lisp") dest)
                (substitute* dest (
                  ("^#!/usr/bin/env -S sbcl --script")
                  (string-append "#!" sbcl "/bin/sbcl --script")))
                (chmod dest #o555)))
            '("kblm" "monman" "status"))))))
    (inputs (list
      sbcl))
    (propagated-inputs (list
      sbcl-cl-ppcre
      sbcl-local-time))
    (home-page "https://github.com/bakospe/wmutils")
    (synopsis "Window manager utilities")
    (description "Provides keyboard layout, monitor, and system status utilities.")
    (license license:gpl3)))

