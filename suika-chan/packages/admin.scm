(define-module (suika-chan packages admin)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages check)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages ncurses)
  #:use-module (gnu packages python)
  #:use-module (gnu packages xdisorg)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix build-system cmake)
  #:use-module ((guix licenses) #:prefix license:))
(define-public nvtop
  (package
    (name "nvtop")
    (version "4.0.0")
    (source (origin
      (method git-fetch)
      (uri (git-reference
        (url "https://github.com/Syllo/nvtop")
        (commit version)))
      (file-name (git-file-name name version))
      (sha256 (base32 "0d3ps7ksp17d9y0bgqy4y8967ndymnkfgg6smdv3vr0176vq92lj"))))
    (build-system cmake-build-system)
    (arguments (list
      #:configure-flags #~'(
        "-DBUILD_TESTING=ON"
        "-DNVTOP_BUILD_LAYOUT_PREVIEW=ON")
      #:phases #~(modify-phases %standard-phases
        (add-after 'unpack 'patch-shell-paths
          (lambda* (#:key inputs #:allow-other-keys)
            (substitute*
              '("src/aggregator_source.cpp"
                "tests/processInfoTests.cpp")
              (("/bin/sh") (search-input-file inputs "bin/sh")))))
        (add-after 'unpack 'patch-libdrm-paths
          (lambda* (#:key inputs #:allow-other-keys)
            (substitute*
              '("src/extract_gpuinfo_amdgpu.c"
                "src/extract_gpuinfo_mali_common.c"
                "src/extract_gpuinfo_msm.c"
                "src/extract_gpuinfo_radeon.c")
              (
                ("\"libdrm\\.so\"")
                (string-append
                  "\""
                  (assoc-ref inputs "libdrm")
                  "/lib/libdrm.so.2\""))))))))
    (native-inputs (list
      bash-minimal
      googletest
      procps
      python))
    (inputs (list
      eudev
      libdrm
      ncurses))
    (home-page "https://github.com/Syllo/nvtop")
    (synopsis "GPU and accelerator process monitor")
    (description "NVTOP is an htop-like task monitor for GPUs and accelerators.")
    (license license:gpl3+)))

