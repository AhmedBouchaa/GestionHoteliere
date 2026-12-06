public class AuthTest {

    public static void main(String[] args) throws Exception {
        Auth.Session ok = Auth.authentifier("mtrabelsi", "mtrabelsi#2026");
        if (ok == null) {
            throw new IllegalStateException("Authentification administrateur échouée");
        }
        System.out.println("AUTH OK: " + ok.getLogin() + " / " + ok.getRole());

        Auth.Session chef = Auth.authentifier("sgharbi", "sgharbi#2026");
        if (chef == null) {
            throw new IllegalStateException("Authentification chef échouée");
        }
        System.out.println("AUTH OK: " + chef.getLogin() + " / " + chef.getRole());

        Auth.Session bad = Auth.authentifier("mtrabelsi", "mauvais");
        if (bad != null) {
            throw new IllegalStateException("Mauvais mot de passe accepté");
        }
        System.out.println("AUTH KO attendu: mauvais mot de passe refusé");
    }
}
