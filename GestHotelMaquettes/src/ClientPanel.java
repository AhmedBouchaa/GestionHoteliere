import java.awt.BorderLayout;
import java.sql.SQLException;
import javax.swing.JComboBox;
import javax.swing.JComponent;
import javax.swing.JOptionPane;
import javax.swing.JPanel;
import javax.swing.JTable;
import javax.swing.JTextField;
import javax.swing.table.DefaultTableModel;

public class ClientPanel extends ModulePanel {

    private static final String[] COLONNES = {
        "Id", "Type", "Nom", "Prénom", "Téléphone", "Email", "Actif"
    };

    private final JTable table;

    public ClientPanel(String login, String role, ResponseArea responseArea) {
        super("Gestion des clients",
                "Création, modification, suppression logique et recherche des clients",
                login, role, responseArea);

        table = creerTable(modeleVide());

        JPanel contenu = new JPanel(new BorderLayout(8, 8));
        contenu.setOpaque(false);
        contenu.add(creerBarreActions(
                bouton("Nouveau client", this::ajouter),
                bouton("Modifier", this::modifier),
                bouton("Supprimer", this::supprimer),
                bouton("Rechercher", this::rechercher),
                bouton("Actualiser", this::charger)
        ), BorderLayout.NORTH);
        contenu.add(scrollTable(table), BorderLayout.CENTER);
        add(contenu, BorderLayout.CENTER);

        charger();
    }

    private DefaultTableModel modeleVide() {
        return new DefaultTableModel(COLONNES, 0) {
            @Override
            public boolean isCellEditable(int row, int column) {
                return false;
            }
        };
    }

    private void charger() {
        try {
            DefaultTableModel modele = DbCall.rechercher(
                    "PKG_CLIENT.rechercher(?)", COLONNES,
                    DbCall.P.texte(login));
            remplacerModele(table, modele);
            info("Clients chargés : " + modele.getRowCount());
        } catch (SQLException ex) {
            erreur(ex);
        }
    }

    private void rechercher() {
        JTextField id = champ("");
        JTextField nom = champ("");
        JComboBox<String> type = combo("Tous", "PHYSIQUE", "MORALE");
        JTextField telephone = champ("");
        JTextField email = champ("");
        JComboBox<String> inactifs = combo("Non", "Oui");

        JPanel form = formulaire(
                new String[]{"Id", "Nom ou prénom", "Type", "Téléphone", "Email",
                    "Inclure les inactifs"},
                new JComponent[]{id, nom, type, telephone, email, inactifs});

        int choix = JOptionPane.showConfirmDialog(this, form, "Rechercher des clients",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            String typeChoisi = type.getSelectedIndex() == 0
                    ? null : (String) type.getSelectedItem();
            String avecInactifs = inactifs.getSelectedIndex() == 1 ? "O" : "N";
            DefaultTableModel modele = DbCall.rechercher(
                    "PKG_CLIENT.rechercher(?, ?, ?, ?, ?, ?, ?)", COLONNES,
                    DbCall.P.texte(login),
                    DbCall.P.nombre(lireEntier(id.getText())),
                    DbCall.P.texte(texteOuNull(nom.getText())),
                    DbCall.P.texte(typeChoisi),
                    DbCall.P.texte(texteOuNull(telephone.getText())),
                    DbCall.P.texte(texteOuNull(email.getText())),
                    DbCall.P.texte(avecInactifs));
            remplacerModele(table, modele);
            info("Résultat de recherche : " + modele.getRowCount() + " client(s)");
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void ajouter() {
        JComboBox<String> type = combo("PHYSIQUE", "MORALE");
        JTextField nom = champ("");
        JTextField prenom = champ("");
        JTextField telephone = champ("");
        JTextField email = champ("");

        JPanel form = formulaire(
                new String[]{"Type", "Nom", "Prénom (physique uniquement)",
                    "Téléphone", "Email"},
                new JComponent[]{type, nom, prenom, telephone, email});

        int choix = JOptionPane.showConfirmDialog(this, form, "Nouveau client",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            int id = DbCall.procedureSortieNombre(
                    "PKG_CLIENT.ajouter(?, ?, ?, ?, ?, ?, ?)", 7,
                    DbCall.P.texte(login),
                    DbCall.P.texte((String) type.getSelectedItem()),
                    DbCall.P.texte(texteOuNull(nom.getText())),
                    DbCall.P.texte(texteOuNull(prenom.getText())),
                    DbCall.P.texte(texteOuNull(telephone.getText())),
                    DbCall.P.texte(texteOuNull(email.getText())));
            ok("Client créé : id " + id);
            charger();
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void modifier() {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        Integer id = entierCellule(table, ligne, 0);
        JComboBox<String> type = combo("PHYSIQUE", "MORALE");
        type.setSelectedItem(texteCellule(table, ligne, 1));
        JTextField nom = champ(texteCellule(table, ligne, 2));
        JTextField prenom = champ(texteCellule(table, ligne, 3));
        JTextField telephone = champ(texteCellule(table, ligne, 4));
        JTextField email = champ(texteCellule(table, ligne, 5));

        JPanel form = formulaire(
                new String[]{"Id", "Type", "Nom", "Prénom", "Téléphone", "Email"},
                new JComponent[]{champ(String.valueOf(id)), type, nom, prenom,
                    telephone, email});
        ((JTextField) form.getComponent(1)).setEditable(false);

        int choix = JOptionPane.showConfirmDialog(this, form, "Modifier le client",
                JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (choix != JOptionPane.OK_OPTION) {
            return;
        }

        try {
            DbCall.executer("PKG_CLIENT.modifier(?, ?, ?, ?, ?, ?, ?)",
                    DbCall.P.texte(login),
                    DbCall.P.nombre(id),
                    DbCall.P.texte((String) type.getSelectedItem()),
                    DbCall.P.texte(texteOuNull(nom.getText())),
                    DbCall.P.texte(texteOuNull(prenom.getText())),
                    DbCall.P.texte(texteOuNull(telephone.getText())),
                    DbCall.P.texte(texteOuNull(email.getText())));
            ok("Client id " + id + " modifié");
            charger();
        } catch (Exception ex) {
            erreur(ex);
        }
    }

    private void supprimer() {
        int ligne = ligneSelectionnee(table);
        if (ligne < 0) {
            return;
        }

        Integer id = entierCellule(table, ligne, 0);
        String nom = texteCellule(table, ligne, 2);
        if (!confirmer("Supprimer logiquement le client " + nom + " (id " + id + ") ?")) {
            return;
        }

        try {
            DbCall.executer("PKG_CLIENT.supprimer(?, ?)",
                    DbCall.P.texte(login), DbCall.P.nombre(id));
            ok("Client id " + id + " supprimé logiquement");
            charger();
        } catch (SQLException ex) {
            erreur(ex);
        }
    }
}
