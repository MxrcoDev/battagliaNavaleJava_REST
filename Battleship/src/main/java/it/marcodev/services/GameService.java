package it.marcodev.services;

import java.util.ArrayList;
import java.util.concurrent.ConcurrentHashMap;

import it.marcodev.dto.requestDTO.CreateShipPlacementRequest;
import it.marcodev.dto.requestDTO.CreateShipRequest;
import it.marcodev.dto.responseDTO.GetBoardResponse;
import it.marcodev.dto.responseDTO.GetGamesResponse;
import it.marcodev.dto.responseDTO.GetHitResponse;
import it.marcodev.enums.GameResult;
import it.marcodev.enums.shipEnums.GameOrientationShips;
import it.marcodev.enums.shipEnums.GameShips;
import it.marcodev.game.GameManager;
import it.marcodev.models.Game;
import it.marcodev.models.Hit;
import it.marcodev.models.Player;
import it.marcodev.models.Ship;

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


    //NOTARE BENE, se in futuro verrà modificato
    //o eliminato lo short polling(per esempio con il rimpiazzo con l'SSE JAKARTA)
    //con i messaggi in contemporanea a più utenti basterà
    //chiamare removeFinishedGame se la partita finisce
    //altrimenti deleteGame
    public synchronized boolean deleteGame(int id, Player p) {
    Game game = games.get(id);
    if (game != null && p != null &&
            (game.getP1().getUuid().equals(p.getUuid()) ||
            (game.getP2() != null && game.getP2().getUuid().equals(p.getUuid())))) 
                return removeGameInternal(id, game);
    
        return false;
    }

    private synchronized boolean removeGameInternal(int id, Game game)
    {
        if (game.getP1() != null && game.getP1().getCurrentGameId() == game.getId()) 
                game.getP1().setCurrentGame(0);
        
        if (game.getP2() != null && game.getP2().getCurrentGameId() == game.getId()) 
                game.getP2().setCurrentGame(0);
        
        return games.remove(id, game);
    }

    public synchronized void removeFinishedGame(Game game)
    {
        if (game != null)
            removeGameInternal(game.getId(), game);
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

    public GetHitResponse hitToDTO(Game game, Hit hit)
    {
        GetHitResponse response = new GetHitResponse();

        response.setResult(hit.getStatus());
        response.setStatus(game.getStatus());
        response.setX(hit.getX());
        response.setY(hit.getY());

        return response;
    }

    public synchronized GetBoardResponse boardToDTO(GameManager manager, String uuid)
    {
        GetBoardResponse board = new GetBoardResponse();

        board.setMyShips(manager.getMyShips(uuid));
        board.setMyShots(manager.getMyShots(uuid));

        return board;
    }

    public synchronized Ship[] requestToShips(CreateShipPlacementRequest shipsDTO)
    {
        CreateShipRequest[] tempShips = shipsDTO.getShips();
        Ship[] ships = new Ship[tempShips.length];

        for(int i = 0; i < tempShips.length; i++)
        {
            CreateShipRequest s = tempShips[i];

            GameShips type = GameShips.valueOf(s.getType());
            GameOrientationShips orientation = GameOrientationShips.valueOf(s.getOrientation());

            ships[i] = new Ship(type, orientation, new Hit(s.getX(), s.getY()));
        }

        return ships;   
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

    public synchronized boolean inGame(Game game, Player player)
    {
        if (game == null || player == null)
            return false;

        return (game.getP1() != null && game.getP1().getUuid().equals(player.getUuid())) ||
                (game.getP2() != null && game.getP2().getUuid().equals(player.getUuid()));
    }
}
