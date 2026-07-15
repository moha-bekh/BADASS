.PHONY: all clean fclean re prune show

all:
	@docker build -t p2-host-mbekheir _mbekheir-host
	@docker build -t p2-router-mbekheir _mbekheir-router

clean:
	@docker rm -f p2-host-mbekheir p2-router-mbekheir || true

fclean:
	@docker rm -f p2-host-mbekheir p2-router-mbekheir || true
	@docker rmi -f p2-host-mbekheir p2-router-mbekheir || true

prune:
	@docker system prune -af

show:
	@docker ps -a | grep p2- || true
	@docker images | grep p2- || true

re: fclean all