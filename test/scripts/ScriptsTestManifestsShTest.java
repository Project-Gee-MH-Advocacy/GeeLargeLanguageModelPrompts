public final class ScriptsTestManifestsShTest {
    public static void main(String[] args) throws Exception {
        PromptScript.expect(PromptScript.run("test-manifests", 0), "twelve negative controls");
    }
}
