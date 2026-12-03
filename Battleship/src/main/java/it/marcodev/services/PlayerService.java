package it.marcodev.services;

import it.marcodev.models.Player;
import it.marcodev.repositories.PlayerRepository;

import java.util.UUID;

public class PlayerService {

    private static final PlayerService INSTANCE = new PlayerService();
    private final PlayerRepository repository = PlayerRepository.getInstance();

    private PlayerService() {}

    public static PlayerService getInstance() {
        return INSTANCE;
    }

    public Player createPlayer(String username) {
        Player player = new Player(username, UUID.randomUUID().toString());

        repository.save(player);

        return player;
    }

    public Player getPlayerByUuid(String uuid) {
        return repository.findByUuid(uuid);
    }
}