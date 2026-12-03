
package it.marcodev.repositories;

import it.marcodev.models.Player;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.List;

public class PlayerRepository {

    private static final PlayerRepository INSTANCE =
            new PlayerRepository();

    private final Path filePath = Path.of(
            System.getProperty("user.home"),
            "battleship-data",
            "players.csv"
    );

    private PlayerRepository() {
        try {
            Files.createDirectories(filePath.getParent());

            if (Files.notExists(filePath)) {
                Files.writeString(
                        filePath,
                        "uuid,username\n",
                        StandardCharsets.UTF_8,
                        StandardOpenOption.CREATE
                );
            }
        } catch (IOException e) {
            throw new IllegalStateException(
                    "Cannot initialize players CSV", e
            );
        }
    }

    public static PlayerRepository getInstance() {
        return INSTANCE;
    }

    public synchronized void save(Player player) {
        if (findByUuid(player.getUuid()) != null) {
            throw new IllegalArgumentException("Player already exists");
        }

        String username = player.getUsername()
                .replace("\"", "\"\"");

        String line = player.getUuid()
                + ",\"" + username + "\"\n";

        try {
            Files.writeString(
                    filePath,
                    line,
                    StandardCharsets.UTF_8,
                    StandardOpenOption.APPEND
            );
        } catch (IOException e) {
            throw new IllegalStateException(
                    "Cannot save player", e
            );
        }
    }

    public synchronized Player findByUuid(String uuid) {
        try {
            List<String> lines = Files.readAllLines(
                    filePath, StandardCharsets.UTF_8
            );

            for (int i = 1; i < lines.size(); i++) {
                String[] parts = lines.get(i).split(",", 2);

                if (parts.length != 2) {
                    continue;
                }

                String storedUuid = parts[0];
                String username = parts[1];

                if (username.startsWith("\"")
                        && username.endsWith("\"")) {
                    username = username.substring(
                            1, username.length() - 1
                    ).replace("\"\"", "\"");
                }

                if (storedUuid.equals(uuid)) {
                    return new Player(username, storedUuid);
                }
            }

            return null;

        } catch (IOException e) {
            throw new IllegalStateException(
                    "Cannot read players CSV", e
            );
        }
    }
}
