package it.marcodev.game;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.Map;

import it.marcodev.enums.GameCellStatus;
import it.marcodev.enums.gameManagerEnums.PlacementResult;
import it.marcodev.enums.gameManagerEnums.ShotResult;
import it.marcodev.filters.BoardValidation;
import it.marcodev.models.Board;
import it.marcodev.models.Hit;
import it.marcodev.models.Ship;

public class GameManager
{

    private final BoardValidation validation = BoardValidation.getInstance();

    private final String p1Uuid;
    private final String p2Uuid;

    private final Map<String, Board> boardPlayers = new HashMap<>();
    private final Map<String, ArrayList<Hit>> shotsPlayers = new HashMap<>();

    private String turnUuid;    
    private String winnerUuid;

    //ultimo colpo sparato nella partita (di chiunque), serve allo short polling
    private String lastShooterUuid;
    private Hit lastShot;

    public synchronized String getTurnUuid(){return turnUuid;}

    public GameManager(String p1Uuid, String p2Uuid)
    {
        this.p1Uuid = p1Uuid;
        this.p2Uuid = p2Uuid;

        shotsPlayers.put(p1Uuid, new ArrayList<>());
        shotsPlayers.put(p2Uuid, new ArrayList<>());

        this.turnUuid = p1Uuid;
    }

    //Salva la board del player, se non l'ha gia' inviata.
    //La validazione della flotta e' di BoardValidation: se la flotta non e' valida
    public synchronized PlacementResult placeShips(String uuid, Ship[] ships)
    {
        if (!isPlayer(uuid))
            return PlacementResult.ACCESS_FORBIDDEN;

        if (boardPlayers.containsKey(uuid))
            return PlacementResult.SHIPS_ALREADY_PLACED;

        validation.validate(ships);

        boardPlayers.put(uuid, new Board(ships));
        
        return PlacementResult.SHIPS_PLACED;
    }

    public synchronized boolean allShipsPlaced()
    {
        return boardPlayers.size() == 2;
    }

    //Se ACCETTABLE_SHOT, lo status del colpo (MISS, HIT o SUNK) e' scritto su "shot"
    public synchronized ShotResult shoot(String uuid, Hit shot)
    {
        if (!isPlayer(uuid))
            return ShotResult.ACCESS_FORBIDDEN;

        if(winnerUuid != null)
            return ShotResult.GAME_FINISHED;

        if (!allShipsPlaced())
            return ShotResult.INVALID_STATE;

        if (!turnUuid.equals(uuid))
            return ShotResult.NOT_YOUR_TURN;

        if (!isInsideGrid(shot))
            return ShotResult.SHOT_OUT_OF_GRID;

        ArrayList<Hit> fired = shotsPlayers.get(uuid);

        if (alreadyFired(fired, shot))
            return ShotResult.SHOT_ALREADY_FIRED;

        //il colpo va sulla board dell'AVVERSARIO
        Board target = boardPlayers.get(opponentOf(uuid));
        GameCellStatus result = applyShot(target, shot);

        shot.setStatus(result);

        Hit saved = new Hit(shot.getX(), shot.getY());   //copia: chi ha chiamato non puo' modificarla
        saved.setStatus(result);
        
        fired.add(saved);

        lastShooterUuid = uuid;
        lastShot = saved;

        if(allSunk(target))
        {
            winnerUuid = uuid;
            return ShotResult.GAME_FINISHED;
        }else{

            turnUuid = opponentOf(uuid);

        }

            

        return ShotResult.ACCEPTABLE_SHOT;
    }

    public synchronized boolean isTurnOf(String uuid)
    {
        return allShipsPlaced() && winnerUuid == null && uuid.equals(turnUuid);
    }

    public synchronized String getWinnerUuid()
    {
        return winnerUuid;
    }

    //per il DTO della situazione: nome nave -> stato delle celle
    public synchronized Map<String, GameCellStatus[]> getMyShips(String uuid)
    {
        Map<String, GameCellStatus[]> result = new LinkedHashMap<>();
        Board board = boardPlayers.get(uuid);

        if (board == null)
            return result;

        for (Ship ship : board.getShipsPlayer())
            result.put(ship.getType().name(), ship.getCellStatuses());

        return result;
    }

    //per il DTO della situazione: i colpi sparati da questo player (copia della lista)
    public synchronized ArrayList<Hit> getMyShots(String uuid)
    {
        ArrayList<Hit> fired = shotsPlayers.get(uuid);

        return fired == null ? new ArrayList<>() : new ArrayList<>(fired);
    }

    //---- short polling ----

    //"Fotografia" della partita dal punto di vista di un player. E' immutabile e contiene
    //ancora gli uuid: la conversione in username e' compito del ShortPollingService.
    public record Snapshot(
        String turnUuid,
        String winnerUuid,
        String lastShooterUuid,
        Hit lastShot,
        ArrayList<Hit> myShots,
        ArrayList<Hit> opponentShots,
        Map<String, GameCellStatus[]> myShips,
        int myShipsAlive,
        int enemyShipsAlive
    ) {}

    //Tutto letto sotto un solo lock: il risultato e' coerente anche se arriva un colpo a meta'
    public synchronized Snapshot snapshot(String uuid)
    {
        String opponent = opponentOf(uuid);

        Hit last = null;
        if (lastShot != null)
        {
            last = new Hit(lastShot.getX(), lastShot.getY());
            last.setStatus(lastShot.getStatus());   //copia: l'originale resta interno
        }

        return new Snapshot(
            turnUuid, winnerUuid, lastShooterUuid, last,
            getMyShots(uuid), getMyShots(opponent), getMyShips(uuid),
            aliveShips(uuid), aliveShips(opponent));
    }

    //navi non ancora affondate di un player (0 se non ha ancora piazzato la flotta)
    private int aliveShips(String uuid)
    {
        Board board = boardPlayers.get(uuid);
        if (board == null)
            return 0;

        int alive = 0;
        for (Ship ship : board.getShipsPlayer())
            if (!ship.isSunk())
                alive++;

        return alive;
    }

    //---- controlli durante la partita ----

    public String opponentOf(String uuid)
    {
        return p1Uuid.equals(uuid) ? p2Uuid : p1Uuid;
    }

    private boolean isPlayer(String uuid)
    {
        return p1Uuid.equals(uuid) || p2Uuid.equals(uuid);
    }

    //il colpo e' dentro la griglia?
    private boolean isInsideGrid(Hit shot)
    {
        return shot.getX() >= 0 && shot.getX() < BoardValidation.GRID_SIZE
                && shot.getY() >= 0 && shot.getY() < BoardValidation.GRID_SIZE;
    }

    //il player ha gia' sparato in questa cella?
    private boolean alreadyFired(ArrayList<Hit> fired, Hit shot)
    {
        for (Hit old : fired)
            if (old.getX() == shot.getX() && old.getY() == shot.getY())
                return true;

        return false;
    }

    //passa il colpo alle navi: solo una puo' contenere la cella, le altre rispondono MISS
    private GameCellStatus applyShot(Board target, Hit shot)
    {
        for (Ship ship : target.getShipsPlayer())
        {
            GameCellStatus r = ship.receiveShot(shot);

            if (r != GameCellStatus.MISS)
                return r;
        }

        return GameCellStatus.MISS;
    }

    private boolean allSunk(Board board)
    {
        for (Ship ship : board.getShipsPlayer())
            if (!ship.isSunk())
                return false;

        return true;
    }
}