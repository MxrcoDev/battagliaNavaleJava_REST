package it.marcodev.dto.responseDTO;

import it.marcodev.enums.GameCellStatus;
import  it.marcodev.enums.GameStatus;

public class GetHitResponse
{
    private GameCellStatus result;

    private GameStatus status;
    
    private int x;
    private int y;

    public GetHitResponse(){}

    public GameCellStatus getResult(){return result;}
    public void setResult(GameCellStatus result){this.result = result;}

    public GameStatus getStatus(){return status;}
    public void setStatus(GameStatus status){this.status = status;}

    public int getX(){return x;}
    public void setX(int x){this.x = x;}

    public int getY(){return y;}
    public void setY(int y){this.y = y;}
}
