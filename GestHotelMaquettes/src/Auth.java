import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

public final class Auth {

    public static final class Session {
        private final String login;
        private final String role;

        public Session(String login, String role) {
            this.login = login;
            this.role = role;
        }

        public String getLogin() {
            return login;
        }

        public String getRole() {
            return role;
        }
    }

    private Auth() {
    }

    public static Session authentifier(String login, String password) throws SQLException {
        String sql =
                "SELECT u.ROLE " +
                "FROM UTILISATEUR u " +
                "JOIN EMPLOYE e ON e.IdEmploye = u.IdEmploye " +
                "WHERE LOWER(u.Login) = LOWER(TRIM(?)) " +
                "AND u.MOT_DE_PASSE = LPAD(TO_CHAR(ORA_HASH(?)), 64, '0') " +
                "AND e.STATUT = 'ACTIF'";

        try (Connection conn = Db.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, login);
            ps.setString(2, password);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return new Session(login.trim(), rs.getString("ROLE"));
                }
            }
        }
        return null;
    }
}
