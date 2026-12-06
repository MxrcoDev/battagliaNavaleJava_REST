package it.marcodev.services;

import it.marcodev.dto.GetGamesResponse;
import it.marcodev.enums.GameResult;
import it.marcodev.models.Game;
import it.marcodev.models.Player;

import java.util.ArrayList;
import java.util.concurrent.ConcurrentHashMap;

public class GameService {

    private static final GameService INSTANCE = new GameService();
    private int currentId = 0;
    private final ConcurrentHashMap<Integer, Game> games = new ConcurrentHashMap<>();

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

    public synchronized ArrayList<GetGamesResponse> getGames() {
        ArrayList<GetGamesResponse> gamesResponses = new ArrayList<>();
        for(Game g : games.values()) {
            gamesResponses.add(toDTO(g));
        }

        return gamesResponses;
    }

    public GetGamesResponse toDTO(Game game) {
        GetGamesResponse response = new GetGamesResponse();
        response.setId(game.getId());
        response.setStatus(game.getStatus());
        response.setTimestamp(game.getTimestamp());
        response.setPlayers(game.getP1(), game.getP2());

        return response;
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
