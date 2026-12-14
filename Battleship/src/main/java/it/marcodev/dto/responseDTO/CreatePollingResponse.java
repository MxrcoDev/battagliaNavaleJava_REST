package it.marcodev.dto.responseDTO;

import java.time.LocalDateTime;
import java.util.ArrayList;

import it.marcodev.enums.GameStatus;
import it.marcodev.models.Hit;

public class CreatePollingResponse
{
    private int gameId;
    private GameStatus gameStatus;
    private String currentTurn;
    private String winner;
    private LocalDateTime gameStartedAt;

    private CreateLastActionResponse lastAction;
    private GetBoardResponse myBoard;

    private Integer friendlyShipRemained;

    private ArrayList<Hit> opponentShots;
    private Integer enemyShipsRemained;

    public CreatePollingResponse(){}

    public int getGameId(){return gameId;}
    public void setGameId(int gameId){this.gameId = gameId;}

    public GameStatus getGameStatus(){return gameStatus;}
    public void setGameStatus(GameStatus gameStatus){this.gameStatus = gameStatus;}

    public String getCurrentTurn(){return currentTurn;}
    public void setCurrentTurn(String currentTurn){this.currentTurn = currentTurn;}

    public String getWinner(){return winner;}
    public void setWinner(String winner){this.winner = winner;}

    public LocalDateTime getGameStartedAt(){return gameStartedAt;}
    public void setGameStartedAt(LocalDateTime gameStartedAt){this.gameStartedAt = gameStartedAt;}

    public CreateLastActionResponse getLastAction(){return lastAction;}
    public void setLastAction(CreateLastActionResponse lastAction){this.lastAction = lastAction;}

    public GetBoardResponse getMyBoard(){return myBoard;}
    public void setMyBoard(GetBoardResponse myBoard){this.myBoard = myBoard;}

    public Integer getFriendlyShipRemained(){return friendlyShipRemained;}
    public void setFriendlyShipRemained(Integer friendlyShipRemained){this.friendlyShipRemained = friendlyShipRemained;}

    public ArrayList<Hit> getOpponentShots(){return opponentShots;}
    public void setOpponentShots(ArrayList<Hit> opponentShots){this.opponentShots = opponentShots;}

    public Integer getEnemyShipsRemained(){return enemyShipsRemained;}
    public void setEnemyShipsRemained(Integer enemyShipsRemained){this.enemyShipsRemained = enemyShipsRemained;}
}