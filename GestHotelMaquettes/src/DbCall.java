import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import javax.swing.table.DefaultTableModel;

public final class DbCall {

    public static final class P {
        private final Object value;
        private final int type;

        private P(Object value, int type) {
            this.value = value;
            this.type = type;
        }

        public static P texte(String value) {
            return new P(value, Types.VARCHAR);
        }

        public static P nombre(Integer value) {
            return new P(value, Types.NUMERIC);
        }

        public static P decimal(java.math.BigDecimal value) {
            return new P(value, Types.NUMERIC);
        }

        public static P date(java.sql.Date value) {
            return new P(value, Types.DATE);
        }

        public static P nulTexte() {
            return new P(null, Types.VARCHAR);
        }

        public static P nulNombre() {
            return new P(null, Types.NUMERIC);
        }

        public static P nulDate() {
            return new P(null, Types.DATE);
        }
    }

    private DbCall() {
    }

    public static DefaultTableModel rechercher(String appel, String[] colonnes, P... params)
            throws SQLException {
        try (Connection conn = Db.getConnection();
             CallableStatement cs = conn.prepareCall("BEGIN ? := " + appel + "; END;")) {
            cs.registerOutParameter(1, -10);
            binder(cs, 2, params);
            cs.execute();
            try (ResultSet rs = (ResultSet) cs.getObject(1)) {
                DefaultTableModel model = new DefaultTableModel(colonnes, 0) {
                    @Override
                    public boolean isCellEditable(int row, int column) {
                        return false;
                    }
                };
                int nbColonnes = rs.getMetaData().getColumnCount();
                while (rs.next()) {
                    Object[] ligne = new Object[nbColonnes];
                    for (int i = 1; i <= nbColonnes; i++) {
                        ligne[i - 1] = rs.getObject(i);
                    }
                    model.addRow(ligne);
                }
                return model;
            }
        }
    }

    public static void executer(String appel, P... params) throws SQLException {
        try (Connection conn = Db.getConnection();
             CallableStatement cs = conn.prepareCall("BEGIN " + appel + "; END;")) {
            binder(cs, 1, params);
            cs.execute();
        }
    }

    public static int fonctionNombre(String appel, P... params) throws SQLException {
        try (Connection conn = Db.getConnection();
             CallableStatement cs = conn.prepareCall("BEGIN ? := " + appel + "; END;")) {
            cs.registerOutParameter(1, Types.NUMERIC);
            binder(cs, 2, params);
            cs.execute();
            return cs.getInt(1);
        }
    }

    public static int procedureSortieNombre(String appel, int positionSortie, P... params)
            throws SQLException {
        try (Connection conn = Db.getConnection();
             CallableStatement cs = conn.prepareCall("BEGIN " + appel + "; END;")) {
            cs.registerOutParameter(positionSortie, Types.NUMERIC);
            binder(cs, 1, params);
            cs.execute();
            return cs.getInt(positionSortie);
        }
    }

    private static void binder(CallableStatement cs, int debut, P... params)
            throws SQLException {
        for (int i = 0; i < params.length; i++) {
            binder(cs, debut + i, params[i]);
        }
    }

    private static void binder(CallableStatement cs, int index, P p) throws SQLException {
        if (p == null || p.value == null) {
            int type = p == null ? Types.VARCHAR : p.type;
            cs.setNull(index, type);
        } else if (p.value instanceof java.sql.Date) {
            cs.setDate(index, (java.sql.Date) p.value);
        } else if (p.value instanceof java.math.BigDecimal) {
            cs.setBigDecimal(index, (java.math.BigDecimal) p.value);
        } else if (p.value instanceof Double || p.value instanceof Float) {
            cs.setDouble(index, ((Number) p.value).doubleValue());
        } else if (p.value instanceof Long) {
            cs.setLong(index, ((Number) p.value).longValue());
        } else if (p.value instanceof Number) {
            cs.setInt(index, ((Number) p.value).intValue());
        } else {
            cs.setString(index, String.valueOf(p.value));
        }
    }
}
