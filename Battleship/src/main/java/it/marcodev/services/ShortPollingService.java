package it.marcodev.services;

import it.marcodev.dto.responseDTO.CreateLastActionResponse;
import it.marcodev.dto.responseDTO.CreatePollingResponse;
import it.marcodev.dto.responseDTO.GetBoardResponse;
import it.marcodev.enums.GameStatus;
import it.marcodev.game.GameManager;
import it.marcodev.models.Game;
import it.marcodev.models.Player;

// Singleton manuale come GameService: il service e' senza stato, quindi non serve ne' @Inject ne' synchronized.
// Nella risposta i giocatori sono identificati dallo USERNAME: l'uuid e' il token di accesso e non deve mai uscire.
public class ShortPollingService
{
    private static final ShortPollingService INSTANCE = new ShortPollingService();

    private ShortPollingService() {}

    public static ShortPollingService getInstance(){return INSTANCE;}
    
    public CreatePollingResponse statusToDTO(Game game, Player player)
    {

        GameStatus status = game.getStatus();   // letto una sola volta

        return switch (status)
        {
            case WAITING, READY -> 
                toWaitingOrReadyDTO(game, status);
                
            case IN_PROGRESS, FINISHED -> 
                toPlayDTO(game, status, player);
        };
    }

    // Nessun dato di gioco: o manca l'avversario o le navi non sono ancora tutte piazzate
    private CreatePollingResponse toWaitingOrReadyDTO(Game game, GameStatus status)
    {
        CreatePollingResponse response = new CreatePollingResponse();
        response.setGameId(game.getId());
        response.setGameStartedAt(game.getTimestamp());
        response.setGameStatus(status);

        return response;    // gli altri campi restano null
    }

    // IN_PROGRESS e FINISHED: stessi dati, cambia solo il turno
    private CreatePollingResponse toPlayDTO(Game game, GameStatus status, Player player)
    {
        CreatePollingResponse response = new CreatePollingResponse();
        response.setGameId(game.getId());
        response.setGameStartedAt(game.getTimestamp());
        response.setGameStatus(status);

        GameManager manager = game.getGameManager();
        if (manager == null)
            return response;

        // una sola lettura sotto lock del manager: dati coerenti anche se arriva un colpo nel frattempo
        GameManager.Snapshot s = manager.snapshot(player.getUuid());

        boolean over = status == GameStatus.FINISHED || s.winnerUuid() != null;

        response.setCurrentTurn(over ? null : usernameOf(game, s.turnUuid()));
        response.setWinner(usernameOf(game, s.winnerUuid()));

        GetBoardResponse board = new GetBoardResponse();
        board.setMyShips(s.myShips());
        board.setMyShots(s.myShots());
        response.setMyBoard(board);

        response.setOpponentShots(s.opponentShots());

        response.setFriendlyShipRemained(s.myShipsAlive());
        response.setEnemyShipsRemained(s.enemyShipsAlive());

        // ultimo colpo sparato (di chiunque), presente anche a partita finita
        if (s.lastShot() != null)
        {
            CreateLastActionResponse lastAction = new CreateLastActionResponse();
            lastAction.setPlayerId(usernameOf(game, s.lastShooterUuid()));
            lastAction.setLastHit(s.lastShot());
            response.setLastAction(lastAction);
        }

        return response;
    }

    private String usernameOf(Game game, String uuid)
    {
        if (uuid == null)
            return null;

        Player p1 = game.getP1();
        Player p2 = game.getP2();

        if (p1 != null && uuid.equals(p1.getUuid()))
            return p1.getUsername();

        if (p2 != null && uuid.equals(p2.getUuid()))
            return p2.getUsername();

        return null;
    }
}