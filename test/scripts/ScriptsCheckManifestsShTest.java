import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

public final class ScriptsCheckManifestsShTest {
    public static void main(String[] args) throws Exception {
        if (!PromptScript.run("check-manifests", 0).isEmpty()) throw new AssertionError("Unexpected output");
        var root = Files.createTempDirectory("invalid manifest ");
        var scripts = Files.createDirectory(root.resolve("scripts"));
        var data = Files.createDirectory(root.resolve("evaluations"));
        var script = Files.copy(Path.of("scripts/check-manifests.sh"),
                scripts.resolve("check-manifests.sh"));
        var invalid = Files.writeString(data.resolve("instructions.sha256"), "bad v1 audit\n");
        try {
            var child = new ProcessBuilder("bash", script.toString()).redirectErrorStream(true).start();
            PromptScript.expect(String.join(" ", child.inputReader().lines().toList()), "Malformed manifest");
            if (child.waitFor() != 1) throw new AssertionError("Bad manifest accepted");
        } finally {
            for (var file : List.of(script, invalid, scripts, data, root)) Files.delete(file);
        }
    }
}
