import java.awt.Color;
import java.awt.Dimension;
import java.awt.Font;
import java.awt.GridBagConstraints;
import java.awt.GridBagLayout;
import java.awt.Insets;
import javax.swing.JButton;
import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.JOptionPane;
import javax.swing.JPasswordField;
import javax.swing.JTextField;
import javax.swing.SwingUtilities;

public class LoginFrame extends JFrame {

    private final JTextField txtLogin;
    private final JPasswordField txtPassword;
    private final JLabel lblMessage;

    public LoginFrame() {
        setTitle("GestHotel - Connexion");
        setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);
        setSize(460, 330);
        setLocationRelativeTo(null);
        setLayout(new GridBagLayout());
        getContentPane().setBackground(new Color(240, 248, 255));

        GridBagConstraints gbc = new GridBagConstraints();
        gbc.insets = new Insets(8, 8, 8, 8);

        JLabel titre = new JLabel("Hôtel Les Palmiers");
        titre.setFont(new Font("Arial", Font.BOLD, 22));
        titre.setForeground(new Color(0, 102, 204));
        gbc.gridx = 0;
        gbc.gridy = 0;
        gbc.gridwidth = 2;
        add(titre, gbc);

        JLabel sousTitre = new JLabel("Gestion des réservations - Oracle XE");
        sousTitre.setFont(new Font("Arial", Font.ITALIC, 12));
        gbc.gridy = 1;
        add(sousTitre, gbc);

        gbc.gridwidth = 1;
        gbc.gridx = 0;
        gbc.gridy = 2;
        add(new JLabel("Login :"), gbc);

        gbc.gridx = 1;
        txtLogin = new JTextField(16);
        add(txtLogin, gbc);

        gbc.gridx = 0;
        gbc.gridy = 3;
        add(new JLabel("Mot de passe :"), gbc);

        gbc.gridx = 1;
        txtPassword = new JPasswordField(16);
        add(txtPassword, gbc);

        JButton btnLogin = new JButton("Se connecter");
        btnLogin.setPreferredSize(new Dimension(200, 35));
        btnLogin.setFont(new Font("Arial", Font.BOLD, 13));
        btnLogin.setBackground(new Color(0, 102, 204));
        btnLogin.setForeground(Color.WHITE);
        btnLogin.setFocusPainted(false);
        btnLogin.addActionListener(e -> authentifier());
        gbc.gridx = 0;
        gbc.gridy = 4;
        gbc.gridwidth = 2;
        add(btnLogin, gbc);

        lblMessage = new JLabel(" ");
        lblMessage.setForeground(Color.RED);
        gbc.gridy = 5;
        add(lblMessage, gbc);

        JLabel aide = new JLabel("Exemple : sgharbi / sgharbi#2026");
        aide.setFont(new Font("Arial", Font.PLAIN, 10));
        aide.setForeground(Color.GRAY);
        gbc.gridy = 6;
        add(aide, gbc);

        txtPassword.addActionListener(e -> authentifier());
    }

    private void authentifier() {
        String login = txtLogin.getText().trim();
        String password = new String(txtPassword.getPassword());

        if (login.isEmpty() || password.isEmpty()) {
            lblMessage.setText("Login et mot de passe obligatoires");
            return;
        }

        try {
            Auth.Session session = Auth.authentifier(login, password);
            if (session == null) {
                lblMessage.setText("Login, mot de passe ou compte invalide");
                return;
            }
            dispose();
            new MainFrame(session.getLogin(), session.getRole()).setVisible(true);
        } catch (Exception ex) {
            lblMessage.setText("Erreur de connexion à Oracle");
            JOptionPane.showMessageDialog(this, ex.getMessage(),
                    "Erreur base de données", JOptionPane.ERROR_MESSAGE);
        }
    }

    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> new LoginFrame().setVisible(true));
    }
}
