/*

    come esempio è stato seguito il JSON da ottenere per inserire le navi come scritto nel README.md

    Parte:
    POST /games/{gameId}/players/{playerId}/ships

*/

package it.marcodev.dto;

public class CreateShipRequest
{
    
    String type;
    String orientation;

    //obbligatorio Integer, se il campo non è inserito l'attributo di default è 0
    Integer x;
    Integer y;

    public CreateShipRequest(){}

    public String getType(){return type;}
    public void setType(String type){this.type = type;}

    public String getOrientation(){return orientation;}
    public void setOrientation(String orientation){this.orientation = orientation;}

    public Integer getX(){return x;}
    public void setX(Integer x){this.x = x;}

    public Integer getY(){return y;}
    public void setY(Integer y){this.y = y;}

}
