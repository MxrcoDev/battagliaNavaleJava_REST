package it.marcodev.models;

import java.util.UUID;

public class Player {
    private String username;
    private String uuid;

    public Player(String username) {
        this.username = username;
        this.uuid = UUID.randomUUID().toString();
    }

    public String getUsername() {
        return username;
    }

    public String getUuid() {
        return uuid;
    }
}
