class Mtcl < Formula
  desc "Modular Tcl 9.1 with its optional parts in modules loaded on first use"
  homepage "https://github.com/bef/mtcl"
  # No releases yet: a commit of the branch mtcl, the version is Tcl's patch
  # level and the date of the commit.
  url "https://github.com/bef/mtcl/archive/1041474eae29416bcdbb88110ae53c85c9def683.tar.gz"
  version "9.1.1.20261224"
  sha256 "00adc38e9a2c96f836e8fee9a8e3d96d0524eda2c2e9f93855aca213d3de514d"
  license "TCL"
  head "https://github.com/bef/mtcl.git", branch: "mtcl"

  # The build scripts need bash 5.1, macOS has 3.2.
  depends_on "bash" => :build

  on_linux do
    depends_on "zlib-ng-compat"
  end

  def install
    # Everything goes to libexec: tclsh9.1, libtcl9.1, the headers and
    # lib/tcl9.1 have the same names as those of tcl-tk.
    (buildpath/"brew-conf/homebrew.conf").write <<~EOS
      base = distro
      configure += --prefix=#{libexec}
    EOS
    ENV["MTCL_CONFIG_PATH"] = buildpath/"brew-conf"
    ENV["MTCL_BUILD_ROOT"] = buildpath
    # Look for packages where other formulae install them, as tcl-tk does.
    ENV["TCL_PACKAGE_PATH"] = "#{HOMEBREW_PREFIX}/lib"

    begin
      system "mtcl/tools/install.sh", "-p", "homebrew", "-j", ENV.make_jobs.to_s
    ensure
      # The scripts write the output of configure and make to files.
      logs.install Dir["build-homebrew-host/*.log"]
    end

    bin.install_symlink libexec/"bin/tclsh9.1" => "mtclsh"
    man1.install_symlink libexec/"share/man/man1/tclsh.1" => "mtclsh.1"
  end

  def caveats
    <<~EOS
      The interpreter is `mtclsh`, so that mtcl can be installed beside tcl-tk.
      To build an extension against mtcl, use
        --with-tcl=#{opt_libexec}/lib
    EOS
  end

  test do
    (testpath/"test.tcl").write <<~TCL
      puts [package vsatisfies [info patchlevel] 9.1]
      puts [expr {"#{HOMEBREW_PREFIX}/lib" in $auto_path}]
      oo::class create C { method m {} { return oo } }
      puts [[C new] m]
      puts [clock format 0 -gmt 1 -format %Y-%m-%d]
      puts [regexp -inline {b+} abbc]
      puts [zlib gunzip [zlib gzip zlib]]
      puts [exec echo exec]
      puts [scan [encoding convertfrom iso8859-15 \\xa4] %c]
      package require msgcat
      set i [safe::interpCreate]
      puts [interp eval $i {string cat sa fe}]
    TCL
    assert_equal <<~EOS, shell_output("#{bin}/mtclsh test.tcl")
      1
      1
      oo
      1970-01-01
      bb
      zlib
      exec
      8364
      safe
    EOS
  end
end
