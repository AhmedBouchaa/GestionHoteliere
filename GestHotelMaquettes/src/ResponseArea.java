import java.awt.BorderLayout;
import java.awt.Font;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import javax.swing.BorderFactory;
import javax.swing.JButton;
import javax.swing.JLabel;
import javax.swing.JPanel;
import javax.swing.JScrollPane;
import javax.swing.JTextArea;
import javax.swing.SwingUtilities;

public class ResponseArea extends JPanel {

    private static final DateTimeFormatter HEURE =
            DateTimeFormatter.ofPattern("HH:mm:ss");

    private final JTextArea zone;

    public ResponseArea() {
        setLayout(new BorderLayout());
        setBorder(BorderFactory.createTitledBorder("Réponse base de données"));

        zone = new JTextArea(7, 80);
        zone.setEditable(false);
        zone.setFont(new Font("Consolas", Font.PLAIN, 12));
        zone.setLineWrap(true);
        zone.setWrapStyleWord(true);

        JButton effacer = new JButton("Effacer");
        effacer.addActionListener(e -> zone.setText(""));

        JPanel entete = new JPanel(new BorderLayout());
        entete.add(new JLabel("Messages, résultats et erreurs Oracle"), BorderLayout.WEST);
        entete.add(effacer, BorderLayout.EAST);

        add(entete, BorderLayout.NORTH);
        add(new JScrollPane(zone), BorderLayout.CENTER);
    }

    public void info(String message) {
        ajouter("INFO", message);
    }

    public void ok(String message) {
        ajouter("OK", message);
    }

    public void erreur(String message) {
        ajouter("ERREUR", message);
    }

    private void ajouter(String niveau, String message) {
        SwingUtilities.invokeLater(() -> {
            zone.append("[" + LocalTime.now().format(HEURE) + "] "
                    + niveau + " - " + message + "\n");
            zone.setCaretPosition(zone.getDocument().getLength());
        });
    }
}
