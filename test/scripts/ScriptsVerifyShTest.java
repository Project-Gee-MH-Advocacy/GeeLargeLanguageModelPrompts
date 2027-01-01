public final class ScriptsVerifyShTest {
    public static void main(String[] args) throws Exception {
        PromptScript.expect(PromptScript.run("verify", 0), "Verified 11 rendered instructions and all catalogue files.");
    }
}
