class TcllibMtcl < Formula
  desc "Tcllib for mtcl, with some of its packages in C"
  homepage "https://github.com/bef/tcllib"
  # No releases yet: a commit of the branch mtcl, the version is tcllib's and
  # the date of the commit.
  url "https://github.com/bef/tcllib/archive/0660617a861b3827a6504a290d3cc4233a76f659.tar.gz"
  version "2.0.20261219"
  sha256 "b684a5ede790c9742dbc5676501e80207ffc1961e20008b36519c47060c65809"
  license "TCL"
  head "https://github.com/bef/tcllib.git", branch: "mtcl"

  depends_on "mtcl"

  def install
    mtcl = Formula["mtcl"]

    # Below lib/mtcl, which mtclsh searches and tcl-tk doesn't: tcl-tk has a
    # tcllib of its own. Its programs and man pages have the same names, so
    # they are left out here.
    system mtcl.opt_bin/"mtclsh", "installer.tcl", "-no-wait", "-no-gui", "-no-html", "-no-nroff",
           "-no-examples", "-no-apps", "-pkg-path", lib/"mtcl/tcllib2.0"

    # The packages in C have the versions of the Tcl packages they replace.
    # mtclsh prefers them because lib/mtcl/slim comes first in its auto_path.
    (buildpath/"slim").glob("*/module.conf").each do |conf|
      dir = conf.dirname
      system "make", "-C", dir, "install", "TCL_CONFIG=#{mtcl.opt_libexec}/lib/tclConfig.sh",
             "PKGDIR=#{lib}/mtcl/slim/#{dir.basename}"
    end
  end

  test do
    (testpath/"test.tcl").write <<~TCL
      foreach package {json json::write sha1 md5 struct::set base32} {
        set version [package require $package]
        if {![string match */mtcl/slim/* [package ifneeded $package $version]]} {
          puts "$package $version is not the one in C"
        }
      }
      puts [json::json2dict {{"a": [1, 2]}}]
      puts [sha1::sha1 -hex abc]
      puts [struct::set union {a b} {b c}]
      puts [base32::encode abc]
      set version [package require uri]
      puts [string match */mtcl/tcllib2.0/* [package ifneeded uri $version]]
      puts [dict get [uri::split http://example.com/x] host]
    TCL
    assert_equal <<~EOS, shell_output("#{formula_opt_bin("mtcl")}/mtclsh test.tcl")
      a {1 2}
      a9993e364706816aba3e25717850c26c9cd0d89d
      a b c
      MFRGG===
      1
      example.com
    EOS
  end
end
