package it.marcodev.services;

import it.marcodev.models.Game;
import it.marcodev.models.Player;

import java.util.HashMap;
import java.util.concurrent.ConcurrentHashMap;

public class GameService {

    private static final GameService INSTANCE = new GameService();
    private int currentId = 0;
    private ConcurrentHashMap<Integer, Game> games = new ConcurrentHashMap<>();

    public static GameService getInstance() {
        return INSTANCE;
    }

    public synchronized Game createGame(Player p1) {
        currentId++;
        Game game = new Game(currentId, p1);
        games.put(currentId, game);
        return game;
    }

    public HashMap<Integer, Game> getGames() {
        return new HashMap<>(games);
    }

    public Game getGameById(int id) {
        return games.get(id);
    }

    public void joinGame(int id, Player p) {
        Game game = games.get(id);

        if (game == null) {
            throw new IllegalArgumentException("Game not found");
        }

        game.join(p);
    }

    public void removeGame(int id) {
        games.remove(id);
    }
}
