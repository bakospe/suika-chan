(define-module (suika-chan packages ci)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix build-system trivial)
  #:use-module ((guix licenses) #:prefix license:))
(define-public guix-infra
  (package
    (name "guix-infra")
    (version "0.0.19")
    (source (origin
      (method git-fetch)
      (uri (git-reference
        (url "https://github.com/bakospe/guix-infra.git")
        (commit version)))
      (sha256 (base32 "1ys8687glf8lvqjfx8f6bp09w0jwjlqjpx380hyqnnsv4b45zb74"))))
    (build-system trivial-build-system)
    (arguments (list
      #:modules '((guix build utils))
      #:builder #~(begin
        (use-modules (guix build utils))
        (let* (
          (source (assoc-ref %build-inputs "source"))
          (out (assoc-ref %outputs "out"))
          (src (string-append source "/src"))
          (bin (string-append out "/bin")))
          (copy-recursively src bin)))))
    (home-page "https://github.com/bakospe/guix-infra")
    (synopsis "Guix-infra")
    (description "CI/CD Guix scripts.")
    (license license:agpl3)))
(define-public second-guix
  (package
    (name "second-guix")
    (version "0.0.4")
    (source (origin
      (method git-fetch)
      (uri (git-reference
        (url "https://github.com/bakospe/second-guix.git")
        (commit version)))
      (sha256 (base32 "0qiw24rxjl721i3lkyi3k0vv486x4zkmprsgc4hydgi4n66rmv41"))))
    (build-system trivial-build-system)
    (arguments (list
      #:modules '((guix build utils))
      #:builder #~(begin
        (use-modules (guix build utils))
        (let* (
          (source (assoc-ref %build-inputs "source"))
          (out (assoc-ref %outputs "out"))
          (src (string-append source "/src"))
          (share (string-append out "/usr/share/second-guix"))
          (bin (string-append out "/bin")))
          (copy-recursively src share)
          (mkdir-p bin)
          (symlink
            (string-append share "/second-guix.sh")
            (string-append bin "/second-guix"))))))
    (home-page "https://github.com/bakospe/second-guix")
    (synopsis "Second Guix")
    (description "Run Guix with a separate, isolated state.")
    (license license:gpl3)))

