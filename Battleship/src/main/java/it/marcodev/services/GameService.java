package it.marcodev.services;

import it.marcodev.enums.GameResult;
import it.marcodev.models.Game;
import it.marcodev.models.Player;

import java.util.ArrayList;
import java.util.concurrent.ConcurrentHashMap;

public class GameService {

    private static final GameService INSTANCE = new GameService();
    private int currentId = 0;
    private ConcurrentHashMap<Integer, Game> games = new ConcurrentHashMap<>();

    public static GameService getInstance() {
        return INSTANCE;
    }

    public synchronized Game createGame(Player p1) {
        if (p1.getCurrentGameId() != 0) {
            return null;
        }
        currentId++;
        Game game = new Game(currentId, p1);
        p1.setCurrentGame(game.getId());
        games.put(currentId, game);
        return game;
    }

    public synchronized boolean deleteGame(int id, Player p) {
        Game game = games.get(id);
        if(game != null &&
                (game.getP1().getUuid().equals(p.getUuid()) ||
                (game.getP2() != null && game.getP2().getUuid().equals(p.getUuid())))) {
            game.getP1().setCurrentGame(0);

            if (game.getP2() != null) {
                game.getP2().setCurrentGame(0);
            }

            games.remove(id);
            return true;
        }

        return false;
    }

    public ArrayList<Game> getGames() {
        return new ArrayList<Game>(games.values());
    }

    public Game getGameById(int id) {
        return games.get(id);
    }

    public synchronized GameResult joinGame(int id, Player p) {
        Game game = games.get(id);

        if (game == null) {
            return GameResult.GAME_NOT_FOUND;
        }

        return game.join(p);
    }
}
