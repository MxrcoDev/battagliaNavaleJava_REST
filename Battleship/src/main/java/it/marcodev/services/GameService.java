package it.marcodev.services;

import it.marcodev.models.Game;
import it.marcodev.models.Player;

import java.util.HashMap;
import java.util.concurrent.ConcurrentHashMap;

public class GameService {

    private int currentId = 0;
    private ConcurrentHashMap<Integer, Game> games = new ConcurrentHashMap<>();

    public synchronized void createGame(Player p1) {
        currentId++;
        games.put(currentId, new Game(currentId, p1));
    }

    public HashMap<Integer, Game> getGame() {
        return new HashMap<>(games);
    }
}
