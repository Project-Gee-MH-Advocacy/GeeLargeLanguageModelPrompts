public final class ScriptsRenderShTest {
    public static void main(String[] args) throws Exception {
        PromptScript.expect(PromptScript.run("render", 2, "preview", "audit"), "Usage:");
        String single = PromptScript.run("render", 0, "v2", "single");
        String multiple = PromptScript.run("render", 0, "v2", "multiple");
        if (single.isBlank() || multiple.isBlank() || single.equals(multiple)
                || single.contains("{citation}") || multiple.contains("{citation}")) {
            throw new AssertionError("Citation mode not applied");
        }
    }
}
