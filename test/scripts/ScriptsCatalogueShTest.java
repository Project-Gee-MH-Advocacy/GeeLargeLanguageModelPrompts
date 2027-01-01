public final class ScriptsCatalogueShTest {
    public static void main(String[] args) throws Exception {
        PromptScript.expect(PromptScript.run("catalogue", 2, "../v2"), "Unknown prompt catalogue");
        String doc = PromptScript.run("catalogue", 0, "ask-gee/v2");
        PromptScript.expect(doc, "\"2.0.0\"");
        PromptScript.expect(doc, "{citation}");
        if (doc.contains("v2/answer.md")) throw new AssertionError("Unresolved reference");
    }
}
