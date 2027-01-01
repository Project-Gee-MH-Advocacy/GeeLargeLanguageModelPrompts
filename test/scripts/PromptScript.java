import java.util.ArrayList;
import java.util.List;

final class PromptScript {
    static String run(String name, int code, String... args) throws Exception {
        var command = new ArrayList<>(List.of("bash", "scripts/" + name + ".sh"));
        command.addAll(List.of(args));
        var process = new ProcessBuilder(command).redirectErrorStream(true).start();
        String result = new String(process.getInputStream().readAllBytes(), java.nio.charset.StandardCharsets.UTF_8);
        if (process.waitFor() != code) throw new AssertionError(name + " exit " + process.exitValue());
        return result;
    }

    static void expect(String output, String marker) {
        if (!output.contains(marker)) throw new AssertionError("Missing " + marker);
    }
}
