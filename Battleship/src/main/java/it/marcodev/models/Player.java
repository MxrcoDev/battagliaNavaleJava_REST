package it.marcodev.models;

public class Player {
    private final String username;
    private final String uuid;
    private int currentGameId = 0;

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

    public int getCurrentGameId() { return currentGameId; }

    public void setCurrentGame(int currentGameId) { this.currentGameId = currentGameId; }
}
