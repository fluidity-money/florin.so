package gen

import (
	"database/sql"
	"math/big"

	ethCommon "github.com/ethereum/go-ethereum/common"
	"github.com/ethereum/go-ethereum/ethclient"
)

type Resolver struct {
	Db                                       *sql.DB
	AccPubKey                                [32]byte
	AddrBorrowerOperations, AddrSafetyRouter ethCommon.Address
	AddrAccountsFactory, AddrFaucet          ethCommon.Address
	AddrWeth, AddrPriceFeed                  ethCommon.Address
	Client                                   *ethclient.Client
	ChainId                                  *big.Int
}
