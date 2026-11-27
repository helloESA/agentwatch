// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title AgentWatchRegistry — DRAFT v0.1 (revisi 27 Nov 2026: +transferOwnership)
/// @notice DRAF untuk dinilai Esa. Terkompilasi bersih (solc 0.8.20; dicek 22 Nov,
///         dicek ulang 27 Nov 2026). BELUM diaudit, JANGAN di-deploy tanpa keputusan Esa.
/// @notice Dibuat 22 Nov 2026 sebagai langkah pertama jadwal bangun 23–27 Nov 2026.
///         Deploy HANYA dengan konfirmasi per-transaksi Esa (gas keluar dari wallet-nya).
///
/// @dev Prinsip (sesuai konsep yang disetujui 21/11):
///  - Watcher saja: kontrak ini HANYA mencatat daftar sale + siapa yang mengikuti.
///    TIDAK ada deposit, TIDAK ada approval token, TIDAK ada dana user yang dititip.
///  - Gerbang Agent ID beneran: interaksi tulis (follow) hanya untuk alamat dengan
///    balanceOf > 0 di registry Agent ID 0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F
///    (SPACE ID, ERC-721 soulbound). Baca (view) gratis untuk semua orang.
///  - Kuota free claim & totalSupply DIBACA papan dari kontrak sale-nya langsung
///    (pola hook MothWire/Crack yang sudah jalan); registry menyimpan angka acuannya
///    (maxSupply, freeQuota) sebagai metadata, bukan berpura-pura membaca isi
///    kontrak sale yang antarmukanya beda-beda.
interface IAgentID {
    function balanceOf(address owner) external view returns (uint256);
}

contract AgentWatchRegistry {
    address public owner;

    /// @notice Registry Agent ID resmi (SPACE ID, soulbound). Jangan diganti sembarangan.
    IAgentID public constant AGENT_ID =
        IAgentID(0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F);

    struct Sale {
        address saleContract; // alamat kontrak sale agent-gated yang dipantau
        string name; // nama tampilan di papan, mis. "PENGU Agent"
        uint256 maxSupply; // total suplai sale (acuan; angka live dibaca dari saleContract)
        uint256 freeQuota; // kuota free claim (acuan; sisa live dihitung papan)
        bool active; // false = tidak tampil di papan lagi
    }

    Sale[] public sales;

    /// @notice saleId => alamat => sudah follow?
    mapping(uint256 => mapping(address => bool)) public hasFollowed;
    /// @notice saleId => jumlah alamat Agent ID yang follow (penghitung interaksi)
    mapping(uint256 => uint256) public followCount;

    event SaleAdded(uint256 indexed saleId, address indexed saleContract, string name);
    event SaleUpdated(uint256 indexed saleId, uint256 maxSupply, uint256 freeQuota);
    event SaleActiveSet(uint256 indexed saleId, bool active);
    event Followed(uint256 indexed saleId, address indexed follower);
    event OwnershipTransferred(address indexed oldOwner, address indexed newOwner);

    error NotOwner();
    error NotAgentIdHolder();
    error SaleNotActive();
    error AlreadyFollowed();
    error BadSaleId();
    error BadSaleContract();
    error BadNewOwner();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    /// @notice Memindahkan kepemilikan registry ke wallet lain (mis. wallet
    ///         operasional baru Esa). Hanya owner saat ini yang bisa memanggil.
    /// @dev Alamat nol ditolak supaya registry tidak pernah yatim tanpa owner.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert BadNewOwner();
        address oldOwner = owner;
        owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    /// @notice Pemilik menambah satu sale ke daftar pantau. Dipakai saat peluncuran (2–3 sale).
    function addSale(
        address saleContract,
        string calldata name,
        uint256 maxSupply,
        uint256 freeQuota
    ) external onlyOwner returns (uint256 saleId) {
        if (saleContract == address(0)) revert BadSaleContract();
        saleId = sales.length;
        sales.push(
            Sale({
                saleContract: saleContract,
                name: name,
                maxSupply: maxSupply,
                freeQuota: freeQuota,
                active: true
            })
        );
        emit SaleAdded(saleId, saleContract, name);
    }

    /// @notice Koreksi angka acuan sale (mis. kuota resmi berubah). Tidak menyentuh follow.
    function updateSale(
        uint256 saleId,
        uint256 maxSupply,
        uint256 freeQuota
    ) external onlyOwner {
        if (saleId >= sales.length) revert BadSaleId();
        sales[saleId].maxSupply = maxSupply;
        sales[saleId].freeQuota = freeQuota;
        emit SaleUpdated(saleId, maxSupply, freeQuota);
    }

    /// @notice Menonaktifkan sale yang sudah sold out lama / batal, tanpa menghapus jejak.
    function setSaleActive(uint256 saleId, bool active) external onlyOwner {
        if (saleId >= sales.length) revert BadSaleId();
        sales[saleId].active = active;
        emit SaleActiveSet(saleId, active);
    }

    /// @notice SATU-SATUNYA interaksi tulis publik: "Ikuti sale ini".
    /// @dev Digerbang balanceOf Agent ID > 0. Satu alamat = satu follow per sale
    ///      (tidak bisa farming hitungan dengan follow berulang). Tanpa pembayaran.
    function follow(uint256 saleId) external {
        if (saleId >= sales.length) revert BadSaleId();
        if (!sales[saleId].active) revert SaleNotActive();
        if (AGENT_ID.balanceOf(msg.sender) == 0) revert NotAgentIdHolder();
        if (hasFollowed[saleId][msg.sender]) revert AlreadyFollowed();
        hasFollowed[saleId][msg.sender] = true;
        followCount[saleId] += 1;
        emit Followed(saleId, msg.sender);
    }

    /// @notice Pembantu baca untuk "Mesin Cek Nasib": alamat ini pegang Agent ID atau tidak.
    function isAgentIdHolder(address who) public view returns (bool) {
        return AGENT_ID.balanceOf(who) > 0;
    }

    /// @notice Jumlah sale yang pernah didaftar (termasuk yang nonaktif).
    function saleCount() public view returns (uint256) {
        return sales.length;
    }

    /// @notice Satu sale utuh untuk papan. (Getter `sales(i)` bawaan juga bisa dipakai.)
    function getSale(uint256 saleId) public view returns (Sale memory) {
        if (saleId >= sales.length) revert BadSaleId();
        return sales[saleId];
    }
}
