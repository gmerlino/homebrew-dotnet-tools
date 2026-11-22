class Dafny < Formula
  desc "Verification-aware programming language"
  homepage "https://github.com/dafny-lang/dafny/blob/master/README.md"
  url "https://github.com/dafny-lang/dafny/archive/refs/tags/v4.11.0.tar.gz"
  sha256 "05417a2250cea13494318a60d86bd0dc6d9622bd625d9f4fbeb42854462e6798"
  license "MIT"
  revision 1

  # The upstream Java runtime build requires Gradle 8.
  depends_on "gradle@8" => :build
  depends_on "openjdk@21" => [:build, :test]

  depends_on "dotnet@10"
  depends_on "z3"

  def install
    inreplace "global.json", "8.0.111", "10.0.100"
    Dir["Source/**/*.csproj", "Source/**/*.props"].each do |project|
      inreplace project, "net8.0", "net10.0" if File.read(project).include?("net8.0")
    end
    inreplace "Source/Directory.Build.props", "</Project>", <<~XML
        <ItemGroup Condition="'$(TargetFramework)' == 'net10.0'">
          <PackageReference Include="System.Linq.Async" Version="6.0.1" Aliases="legacyasync" />
        </ItemGroup>
      </Project>
    XML
    inreplace "Source/DafnyCore/Backends/CSharp/CsharpBackend.cs", "net8.0", "net10.0"
    inreplace "Source/DafnyCore/DafnyCore.csproj",
              '<Exec Command="dotnet tool run coco',
              '<Exec EnvironmentVariables="DOTNET_ROLL_FORWARD=Major" Command="dotnet tool run coco'
    verify_command = "Source/DafnyDriver/Commands/VerifyCommand.cs"
    inreplace verify_command, "#nullable enable", "extern alias legacyasync;\n#nullable enable"
    inreplace verify_command, "compilation.VerifyAllLazily().ToObservable()",
              "legacyasync::System.Linq.AsyncEnumerable.ToObservable(compilation.VerifyAllLazily())"
    ENV.prepend_path "PATH", formula_opt_bin("dotnet@10")
    ENV["JAVA_HOME"] = if OS.mac?
      formula_opt_libexec("openjdk@21")/"openjdk.jdk/Contents/Home"
    else
      formula_opt_libexec("openjdk@21")
    end
    # Use our `gradle` to build rather than wrapper which uses its own copy
    rm("Source/DafnyRuntime/DafnyRuntimeJava/gradlew")
    inreplace "Source/DafnyRuntime/DafnyRuntime.csproj", 'Command="./gradlew ', 'Command="gradle --no-daemon '

    system "dotnet", "build", "Source/Dafny.sln", "--disable-build-servers"
    libexec.install Dir["Binaries/*", "Scripts/quicktest.sh"]

    (bin/"dafny").write <<~EOS
      #!/bin/bash
      export PATH="#{formula_opt_bin("dotnet@10")}:$PATH"
      exec "#{formula_opt_bin("dotnet@10")}/dotnet" "#{libexec}/Dafny.dll" "$@"
    EOS
  end

  test do
    ENV["UseSharedCompilation"] = "false"
    (testpath/"test.dfy").write <<~EOS
      method Main() {
        var i: nat :| true;
        assert i as int >= -1;
        print "hello, Dafny\\n";
      }
    EOS
    assert_equal "\nDafny program verifier finished with 1 verified, 0 errors\n",
                  shell_output("#{bin}/dafny verify #{testpath}/test.dfy")
    assert_equal "\nDafny program verifier finished with 1 verified, 0 errors\nhello, Dafny\n",
                  shell_output("#{bin}/dafny run #{testpath}/test.dfy")

    ENV["JAVA_HOME"] = Language::Java.java_home("21")
    assert_match(/^\nDafny program verifier finished with 1 verified, 0 errors\n(.*\n)*hello, Dafny\n$/,
                 shell_output("#{bin}/dafny run --target:java #{testpath}/test.dfy"))
  end
end
