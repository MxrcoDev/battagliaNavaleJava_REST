package it.marcodev.models;

public class Player {
    private final String username;
    private final String uuid;

    public Player(String username, String uuid) {
        if (username == null || username.isBlank()) {
            throw new IllegalArgumentException("Invalid username");
        }

        this.username = username;
        this.uuid = uuid;
    }

    public String getUsername() {
        return username;
    }

    public String getUuid() {
        return uuid;
    }
}
