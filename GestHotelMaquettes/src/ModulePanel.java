import java.awt.BorderLayout;
import java.awt.Color;
import java.awt.Component;
import java.awt.Dimension;
import java.awt.FlowLayout;
import java.awt.Font;
import java.awt.GridLayout;
import java.sql.Date;
import java.sql.SQLException;
import javax.swing.BorderFactory;
import javax.swing.JButton;
import javax.swing.JComboBox;
import javax.swing.JComponent;
import javax.swing.JLabel;
import javax.swing.JOptionPane;
import javax.swing.JPanel;
import javax.swing.JScrollPane;
import javax.swing.JTable;
import javax.swing.JTextField;
import javax.swing.ListSelectionModel;
import javax.swing.table.DefaultTableModel;

public abstract class ModulePanel extends JPanel {

    protected static final Color PRIMARY = new Color(0, 102, 204);
    protected static final Color BG_LIGHT = new Color(240, 248, 255);

    protected final String login;
    protected final String role;
    protected final ResponseArea responseArea;

    protected ModulePanel(String titre, String sousTitre, String login,
            String role, ResponseArea responseArea) {
        this.login = login;
        this.role = role;
        this.responseArea = responseArea;

        setLayout(new BorderLayout(8, 8));
        setBackground(BG_LIGHT);
        setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));

        JPanel entete = new JPanel(new BorderLayout());
        entete.setOpaque(false);
        JLabel lblTitre = new JLabel(titre);
        lblTitre.setFont(new Font("Arial", Font.BOLD, 20));
        lblTitre.setForeground(new Color(0, 70, 150));
        entete.add(lblTitre, BorderLayout.NORTH);

        JLabel lblSousTitre = new JLabel(sousTitre);
        lblSousTitre.setFont(new Font("Arial", Font.PLAIN, 12));
        lblSousTitre.setForeground(new Color(80, 80, 80));
        entete.add(lblSousTitre, BorderLayout.SOUTH);
        add(entete, BorderLayout.NORTH);
    }

    protected JPanel creerBarreActions(Component... composants) {
        JPanel barre = new JPanel(new FlowLayout(FlowLayout.LEFT, 6, 4));
        barre.setOpaque(false);
        for (Component composant : composants) {
            barre.add(composant);
        }
        return barre;
    }

    protected JButton bouton(String texte, Runnable action) {
        JButton bouton = new JButton(texte);
        bouton.setFocusPainted(false);
        bouton.addActionListener(e -> action.run());
        return bouton;
    }

    protected JTable creerTable(DefaultTableModel modele) {
        JTable table = new JTable(modele);
        table.setSelectionMode(ListSelectionModel.SINGLE_SELECTION);
        table.setAutoCreateRowSorter(true);
        table.setRowHeight(23);
        table.getTableHeader().setReorderingAllowed(false);
        return table;
    }

    protected JScrollPane scrollTable(JTable table) {
        JScrollPane scroll = new JScrollPane(table);
        scroll.setBorder(BorderFactory.createLineBorder(new Color(200, 210, 225)));
        return scroll;
    }

    protected void remplacerModele(JTable table, DefaultTableModel modele) {
        table.setModel(modele);
        table.setAutoCreateRowSorter(true);
    }

    protected JPanel formulaire(String[] libelles, JComponent[] champs) {
        JPanel panel = new JPanel(new GridLayout(0, 2, 8, 8));
        for (int i = 0; i < libelles.length; i++) {
            panel.add(new JLabel(libelles[i]));
            panel.add(champs[i]);
        }
        return panel;
    }

    protected JTextField champ(String valeur) {
        return new JTextField(valeur == null ? "" : valeur);
    }

    @SuppressWarnings("unchecked")
    protected JComboBox<String> combo(String... valeurs) {
        return new JComboBox<>(valeurs);
    }

    protected int ligneSelectionnee(JTable table) {
        int ligne = table.getSelectedRow();
        if (ligne < 0) {
            JOptionPane.showMessageDialog(this, "Sélectionnez d'abord une ligne.",
                    "Aucune sélection", JOptionPane.WARNING_MESSAGE);
            return -1;
        }
        return table.convertRowIndexToModel(ligne);
    }

    protected String texteCellule(JTable table, int ligneModele, int colonne) {
        Object valeur = table.getModel().getValueAt(ligneModele, colonne);
        return valeur == null ? null : String.valueOf(valeur);
    }

    protected Integer entierCellule(JTable table, int ligneModele, int colonne) {
        Object valeur = table.getModel().getValueAt(ligneModele, colonne);
        if (valeur == null) {
            return null;
        }
        if (valeur instanceof Number) {
            return ((Number) valeur).intValue();
        }
        String texte = String.valueOf(valeur).trim();
        return texte.isEmpty() ? null : Integer.valueOf(texte);
    }

    protected Date dateCellule(JTable table, int ligneModele, int colonne) {
        Object valeur = table.getModel().getValueAt(ligneModele, colonne);
        if (valeur == null) {
            return null;
        }
        if (valeur instanceof Date) {
            return (Date) valeur;
        }
        if (valeur instanceof java.util.Date) {
            return new Date(((java.util.Date) valeur).getTime());
        }
        return Date.valueOf(String.valueOf(valeur));
    }

    protected Integer lireEntier(String texte) {
        String valeur = texte == null ? "" : texte.trim();
        if (valeur.isEmpty()) {
            return null;
        }
        return Integer.valueOf(valeur);
    }

    protected java.math.BigDecimal lireDecimal(String texte) {
        String valeur = texte == null ? "" : texte.trim();
        if (valeur.isEmpty()) {
            return null;
        }
        return new java.math.BigDecimal(valeur);
    }

    protected Date lireDate(String texte) {
        String valeur = texte == null ? "" : texte.trim();
        if (valeur.isEmpty()) {
            return null;
        }
        return Date.valueOf(valeur);
    }

    protected String texteOuNull(String texte) {
        String valeur = texte == null ? "" : texte.trim();
        return valeur.isEmpty() ? null : valeur;
    }

    protected boolean confirmer(String message) {
        return JOptionPane.showConfirmDialog(this, message, "Confirmation",
                JOptionPane.YES_NO_OPTION) == JOptionPane.YES_OPTION;
    }

    protected void ok(String message) {
        responseArea.ok(message);
    }

    protected void info(String message) {
        responseArea.info(message);
    }

    protected void erreur(Exception ex) {
        String message = ex.getMessage();
        if (message == null || message.trim().isEmpty()) {
            message = ex.toString();
        }
        responseArea.erreur(message);
        JOptionPane.showMessageDialog(this, message, "Erreur base de données",
                JOptionPane.ERROR_MESSAGE);
    }

    protected void erreur(String message) {
        responseArea.erreur(message);
        JOptionPane.showMessageDialog(this, message, "Erreur",
                JOptionPane.ERROR_MESSAGE);
    }

    protected void afficherTable(String titre, DefaultTableModel modele) {
        JTable table = new JTable(modele);
        table.setAutoCreateRowSorter(true);
        JScrollPane scroll = new JScrollPane(table);
        scroll.setPreferredSize(new Dimension(700, 320));
        JOptionPane.showMessageDialog(this, scroll, titre,
                JOptionPane.INFORMATION_MESSAGE);
    }

    protected boolean estAdmin() {
        return "ADMINISTRATEUR".equals(role);
    }

    protected boolean estChef() {
        return "CHEF RECEPTIONNISTE".equals(role);
    }

    protected boolean estReceptionniste() {
        return "RECEPTIONNISTE".equals(role);
    }

    protected boolean estFemmeDeChambre() {
        return "FEMME DE CHAMBRE".equals(role);
    }

    protected void executer(String messageOk, String appel, DbCall.P... params) {
        try {
            DbCall.executer(appel, params);
            ok(messageOk);
        } catch (SQLException ex) {
            erreur(ex);
        }
    }
}
