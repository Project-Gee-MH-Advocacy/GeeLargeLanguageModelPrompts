public final class ScriptsTestRecoveryShTest {
    public static void main(String[] args) throws Exception {
        PromptScript.run("test-recovery", 2, "unexpected");
        PromptScript.expect(PromptScript.run("test-recovery", 0), "Rejected fourteen incompatible edits and verified recovery.");
    }
}
