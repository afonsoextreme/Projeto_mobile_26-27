-- phpMyAdmin SQL Dump
-- version 5.2.2
-- https://www.phpmyadmin.net/
--
-- Host: localhost
-- Tempo de geração: 09-Dez-2026 às 09:23
-- Versão do servidor: 8.0.43
-- versão do PHP: 8.2.29

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Base de dados: `ridesync2`
--

-- --------------------------------------------------------

--
-- Estrutura da tabela `edicao`
--

CREATE TABLE `edicao` (
  `edi_id` int NOT NULL,
  `edi_pas_id` int NOT NULL,
  `edi_data_hora` datetime NOT NULL,
  `edi_limite_participantes` int NOT NULL DEFAULT '10',
  `edi_estado` varchar(10) NOT NULL DEFAULT 'agendado',
  `edi_data_criacao` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `edi_data_inicio` datetime DEFAULT NULL,
  `edi_data_fim` datetime DEFAULT NULL,
  `edi_convite_hash` char(64) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `edicao`
--

INSERT INTO `edicao` (`edi_id`, `edi_pas_id`, `edi_data_hora`, `edi_limite_participantes`, `edi_estado`, `edi_data_criacao`, `edi_data_inicio`, `edi_data_fim`, `edi_convite_hash`) VALUES
(1, 1, '2025-09-14 09:30:00', 12, 'terminado', '2025-08-28 18:40:00', '2025-09-14 09:30:00', '2025-09-14 10:58:00', NULL),
(2, 2, '2025-10-05 10:00:00', 10, 'terminado', '2025-09-10 21:15:00', '2025-10-05 10:07:00', '2025-10-05 12:40:00', NULL),
(3, 3, '2025-11-08 16:00:00', 15, 'terminado', '2025-10-20 12:05:00', '2025-11-08 16:12:00', '2025-11-08 18:45:00', NULL),
(4, 4, '2026-03-22 09:00:00', 8, 'cancelado', '2026-02-25 19:30:00', NULL, NULL, NULL),
(5, 5, '2026-04-19 10:00:00', 20, 'terminado', '2026-03-15 10:50:00', '2026-04-19 10:03:00', '2026-04-19 11:30:00', NULL),
(6, 6, '2026-05-16 08:30:00', 10, 'terminado', '2026-04-20 22:10:00', '2026-05-16 08:41:00', '2026-05-16 15:20:00', NULL),
(7, 7, '2026-06-13 09:30:00', 12, 'terminado', '2026-05-25 17:45:00', '2026-06-13 09:30:00', '2026-06-13 12:30:00', NULL),
(8, 4, '2026-06-27 09:00:00', 8, 'terminado', '2026-05-30 11:00:00', '2026-06-27 09:10:00', '2026-06-27 11:05:00', NULL),
(9, 8, '2026-07-11 08:00:00', 15, 'terminado', '2026-06-01 09:30:00', '2026-07-11 08:05:00', '2026-07-11 18:25:00', NULL),
(10, 9, '2026-09-20 09:00:00', 10, 'terminado', '2026-08-30 20:00:00', '2026-09-20 09:18:00', '2026-09-20 12:10:00', NULL),
(11, 10, '2026-10-24 10:00:00', 12, 'terminado', '2026-10-01 11:20:00', '2026-10-24 10:00:00', '2026-10-24 11:40:00', NULL),
(12, 12, '2026-11-15 10:00:00', 15, 'terminado', '2026-10-28 09:10:00', '2026-11-15 10:06:00', '2026-11-15 11:20:00', NULL),
(13, 13, '2026-11-13 21:00:00', 5, 'terminado', '2026-10-30 20:30:00', '2026-11-13 21:04:00', '2026-11-13 22:50:00', NULL),
(14, 3, '2026-11-07 15:30:00', 10, 'terminado', '2026-10-31 10:55:00', '2026-11-07 15:36:00', '2026-11-07 17:58:00', NULL),
(15, 14, '2026-12-08 09:00:00', 12, 'terminado', '2026-11-01 18:00:00', '2026-12-08 09:12:00', '2026-12-08 13:40:00', NULL),
(16, 15, '2026-11-22 09:30:00', 10, 'terminado', '2026-11-02 13:25:00', '2026-11-22 09:35:00', '2026-11-22 11:15:00', NULL),
(17, 16, '2027-01-10 09:00:00', 10, 'agendado', '2026-11-03 21:40:00', NULL, NULL, NULL),
(18, 17, '2027-02-14 10:00:00', 8, 'agendado', '2026-11-05 22:15:00', NULL, NULL, NULL),
(19, 11, '2027-03-20 17:30:00', 6, 'cancelado', '2026-11-10 15:00:00', NULL, NULL, NULL),
(20, 12, '2027-01-17 10:00:00', 15, 'agendado', '2026-11-20 09:00:00', NULL, NULL, NULL),
(21, 5, '2027-04-18 10:00:00', 20, 'agendado', '2026-11-25 10:30:00', NULL, NULL, NULL),
(22, 13, '2027-01-23 21:00:00', 6, 'agendado', '2026-11-28 19:00:00', NULL, NULL, NULL),
(23, 51, '2026-12-11 21:00:00', 10, 'emCurso', '2026-11-30 20:00:00', '2026-12-11 21:05:00', NULL, NULL),
(24, 11, '2026-11-28 17:30:00', 6, 'cancelado', '2026-10-25 15:00:00', NULL, NULL, NULL),
(25, 18, '2026-11-07 15:30:00', 10, 'emCurso', '2026-10-31 10:55:00', '2026-11-07 15:36:00', NULL, NULL),
(26, 19, '2026-11-08 14:25:00', 10, 'agendado', '2026-11-08 13:17:27', NULL, NULL, NULL),
(27, 20, '2026-11-08 23:30:00', 10, 'terminado', '2026-11-08 22:13:43', '2026-11-12 14:54:41', '2026-11-12 14:54:45', NULL),
(28, 21, '2026-11-12 18:54:00', 10, 'terminado', '2026-11-12 14:54:26', '2026-11-16 14:39:27', '2026-11-16 14:39:42', NULL),
(29, 22, '2026-11-16 20:38:00', 10, 'terminado', '2026-11-16 14:38:47', '2026-11-16 14:43:46', '2026-11-16 14:49:38', NULL),
(30, 23, '2026-11-17 18:02:00', 10, 'terminado', '2026-11-17 15:02:19', '2026-11-17 17:03:39', '2026-11-17 17:05:28', NULL),
(31, 24, '2026-11-17 22:42:00', 10, 'terminado', '2026-11-17 17:42:26', '2026-11-17 17:42:42', '2026-11-17 17:43:29', NULL),
(32, 25, '2026-11-17 20:04:00', 10, 'terminado', '2026-11-17 18:04:34', '2026-11-17 18:05:12', '2026-11-17 18:05:43', NULL),
(33, 26, '2026-11-20 14:00:00', 10, 'terminado', '2026-11-19 16:39:05', '2026-11-19 16:39:14', '2026-11-19 16:41:08', NULL),
(34, 27, '2026-11-20 16:40:00', 10, 'terminado', '2026-11-19 16:40:26', '2026-11-19 16:41:17', '2026-11-19 16:45:47', NULL),
(35, 28, '2026-11-19 20:46:00', 10, 'terminado', '2026-11-19 16:46:29', '2026-11-19 16:46:54', '2026-11-19 16:51:52', NULL),
(36, 29, '2026-11-19 18:52:00', 10, 'terminado', '2026-11-19 16:52:34', '2026-11-19 16:52:56', '2026-11-19 16:59:28', NULL),
(37, 30, '2026-11-19 19:54:00', 10, 'terminado', '2026-11-19 16:54:45', '2026-11-19 17:05:04', '2026-11-19 17:10:15', NULL),
(38, 31, '2026-11-19 18:30:00', 10, 'terminado', '2026-11-19 17:18:37', '2026-11-19 17:18:46', '2026-11-19 17:30:42', NULL),
(39, 32, '2026-11-20 16:36:00', 10, 'terminado', '2026-11-20 15:36:49', '2026-11-20 15:37:13', '2026-11-20 15:43:19', NULL),
(40, 33, '2026-11-24 17:34:00', 10, 'terminado', '2026-11-24 15:34:31', '2026-11-24 15:34:43', '2026-11-25 15:16:28', NULL),
(41, 34, '2026-11-30 18:30:00', 10, 'terminado', '2026-11-25 15:15:14', '2026-11-25 15:15:26', '2026-11-25 15:39:33', NULL),
(42, 35, '2026-11-26 15:44:00', 10, 'emCurso', '2026-11-25 15:44:24', '2026-11-25 15:44:55', NULL, NULL),
(43, 36, '2026-12-01 14:05:00', 10, 'terminado', '2026-12-01 01:05:30', '2026-12-01 01:05:54', '2026-12-01 01:12:58', NULL),
(44, 37, '2026-12-01 13:17:00', 10, 'terminado', '2026-12-01 01:17:04', '2026-12-01 01:17:17', '2026-12-01 01:23:12', NULL),
(45, 38, '2026-12-02 11:30:00', 10, 'agendado', '2026-12-01 20:57:17', NULL, NULL, 'c3a10a13371a72348421169560414c62028917aa77843ca53731661d77735b25'),
(46, 39, '2026-12-04 18:02:00', 10, 'agendado', '2026-12-04 01:02:37', NULL, NULL, '8cc18449b760515f133d53c1e092fd34a749fd7237ac68f003330cd82e25c430'),
(47, 40, '2026-12-04 14:04:00', 10, 'emCurso', '2026-12-04 01:04:50', '2026-12-04 16:37:04', NULL, 'a83d0e05406e7235f447bcd256970e8ac17b54c09e16c46c61f76ed78e20213a'),
(48, 41, '2026-12-26 15:16:00', 10, 'agendado', '2026-12-04 01:16:08', NULL, NULL, 'fece63304c2ca8f89a38f109765d1e871adb6e45ecc6860c4d78daafdbb7dff1'),
(49, 42, '2026-12-04 18:30:00', 10, 'emCurso', '2026-12-04 17:12:08', '2026-12-04 17:13:03', NULL, 'cd28cbfbc86f414a8ade8377a2f84d4e6008ec7e35cd577438995cb87d093efc'),
(50, 43, '2026-12-04 18:46:00', 10, 'agendado', '2026-12-04 17:46:16', NULL, NULL, NULL),
(51, 44, '2026-12-05 18:47:00', 10, 'terminado', '2026-12-04 17:47:23', '2026-12-04 17:49:53', '2026-12-04 19:53:56', '9367aeeceae5e460330c63f4d40a04f3b68304586475fde8f61dc70249ab724c'),
(52, 45, '2026-12-05 15:50:00', 10, 'terminado', '2026-12-04 19:50:15', '2026-12-04 19:52:40', '2026-12-04 19:53:37', 'f3febce752016baa7ffd753e49a9bfdf4fd9804c89190bea904bafbe9c135620'),
(53, 46, '2026-12-05 20:54:00', 10, 'agendado', '2026-12-04 19:54:47', NULL, NULL, 'bea0dc111fbb8dacaa85d2531ee01233f0e2b47cfde60a82fe14e284bb48b989'),
(54, 47, '2026-12-05 11:00:00', 10, 'agendado', '2026-12-04 20:06:39', NULL, NULL, NULL),
(55, 48, '2026-12-04 21:47:00', 10, 'emCurso', '2026-12-04 20:47:22', '2026-12-04 20:47:37', NULL, NULL),
(56, 49, '2026-12-04 21:48:00', 10, 'terminado', '2026-12-04 20:48:24', '2026-12-04 20:48:37', '2026-12-04 20:50:42', NULL),
(57, 50, '2026-12-04 22:51:00', 10, 'terminado', '2026-12-04 20:51:18', '2026-12-04 20:51:33', '2026-12-04 21:01:33', NULL),
(58, 52, '2026-12-07 17:15:00', 10, 'terminado', '2026-12-07 15:15:22', '2026-12-07 15:15:35', '2026-12-07 15:16:22', NULL),
(59, 53, '2026-12-08 17:16:00', 10, 'emCurso', '2026-12-07 15:16:53', '2026-12-07 15:17:05', NULL, NULL),
(60, 54, '2026-12-07 17:04:00', 10, 'agendado', '2026-12-07 16:04:59', NULL, NULL, '0c51d98586666c60554d3e0da3ed5c31e0886296e40049c1015b124a0211b543'),
(61, 55, '2026-12-09 12:30:00', 10, 'terminado', '2026-12-08 20:23:04', '2026-12-08 20:24:55', '2026-12-08 20:25:47', '41e7b16b273d98b74a9b341670a40854ee8c3a2dfb654272d91ce7fb22bc75e9'),
(62, 56, '2026-12-09 16:37:00', 10, 'agendado', '2026-12-08 20:37:54', NULL, NULL, NULL);

-- --------------------------------------------------------

--
-- Estrutura da tabela `funcao`
--

CREATE TABLE `funcao` (
  `fun_id` int NOT NULL,
  `fun_nome` varchar(30) NOT NULL,
  `fun_descricao` varchar(150) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `funcao`
--

INSERT INTO `funcao` (`fun_id`, `fun_nome`, `fun_descricao`) VALUES
(1, 'Guia', 'Vai à frente do grupo e marca o ritmo'),
(2, 'Vassoura', 'Fecha o grupo para ninguém ficar para trás'),
(3, 'Batedor', 'Sinaliza os cruzamentos e as mudanças de direção'),
(4, 'Mecânico', 'Ajuda em caso de avaria'),
(5, 'Fotógrafo', 'Tira fotografias durante o passeio'),
(6, 'Socorrista', 'Presta os primeiros socorros');

-- --------------------------------------------------------

--
-- Estrutura da tabela `inscricao`
--

CREATE TABLE `inscricao` (
  `ins_id` int NOT NULL,
  `ins_uti_id` int NOT NULL,
  `ins_pas_id` int NOT NULL,
  `ins_vei_id` int DEFAULT NULL,
  `ins_estado` varchar(10) NOT NULL DEFAULT 'confirmada'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `inscricao`
--

INSERT INTO `inscricao` (`ins_id`, `ins_uti_id`, `ins_pas_id`, `ins_vei_id`, `ins_estado`) VALUES
(1, 5, 1, 7, 'confirmada'),
(2, 2, 1, 3, 'confirmada'),
(3, 4, 1, 6, 'confirmada'),
(4, 6, 1, 9, 'confirmada'),
(5, 1, 1, 2, 'confirmada'),
(6, 3, 1, 4, 'cancelada'),
(7, 7, 2, 10, 'confirmada'),
(8, 8, 2, 12, 'confirmada'),
(9, 5, 2, 7, 'confirmada'),
(10, 11, 2, 17, 'confirmada'),
(11, 2, 2, 3, 'confirmada'),
(12, 1, 3, 1, 'confirmada'),
(13, 9, 3, 13, 'confirmada'),
(14, 10, 3, 15, 'confirmada'),
(15, 3, 3, 5, 'confirmada'),
(16, 4, 3, 6, 'confirmada'),
(17, 13, 3, 24, 'confirmada'),
(18, 2, 3, 3, 'cancelada'),
(19, 6, 3, 9, 'confirmada'),
(20, 11, 4, 17, 'confirmada'),
(21, 7, 4, 11, 'confirmada'),
(22, 8, 4, 12, 'confirmada'),
(23, 14, 4, 19, 'confirmada'),
(24, 3, 5, 4, 'confirmada'),
(25, 9, 5, 14, 'confirmada'),
(26, 7, 5, 11, 'confirmada'),
(27, 11, 5, 16, 'confirmada'),
(28, 1, 5, 1, 'confirmada'),
(29, 12, 5, 18, 'confirmada'),
(30, 14, 5, 19, 'cancelada'),
(31, 4, 6, 6, 'confirmada'),
(32, 10, 6, 15, 'confirmada'),
(33, 15, 6, 20, 'confirmada'),
(34, 5, 6, 7, 'confirmada'),
(35, 1, 6, 2, 'confirmada'),
(36, 16, 6, 22, 'confirmada'),
(37, 9, 6, 13, 'cancelada'),
(38, 11, 7, 17, 'confirmada'),
(39, 14, 7, 19, 'confirmada'),
(40, 12, 7, 18, 'confirmada'),
(41, 3, 7, 5, 'confirmada'),
(42, 8, 7, 12, 'confirmada'),
(43, 9, 8, 13, 'confirmada'),
(44, 1, 8, 2, 'confirmada'),
(45, 5, 8, 7, 'confirmada'),
(46, 7, 8, 10, 'confirmada'),
(47, 10, 8, 15, 'confirmada'),
(48, 16, 8, 21, 'confirmada'),
(49, 15, 8, 20, 'confirmada'),
(50, 4, 8, 6, 'confirmada'),
(51, 2, 8, 3, 'confirmada'),
(52, 13, 8, 24, 'confirmada'),
(53, 6, 8, 9, 'cancelada'),
(54, 8, 9, 12, 'confirmada'),
(55, 7, 9, 10, 'confirmada'),
(56, 11, 9, 17, 'confirmada'),
(57, 5, 9, 8, 'confirmada'),
(58, 14, 10, 19, 'confirmada'),
(59, 1, 10, 1, 'confirmada'),
(60, 9, 10, 14, 'confirmada'),
(61, 16, 10, 22, 'confirmada'),
(62, 17, 10, 23, 'confirmada'),
(63, 6, 10, 9, 'confirmada'),
(64, 13, 10, 24, 'confirmada'),
(65, 2, 10, 3, 'cancelada'),
(66, 6, 11, 9, 'confirmada'),
(67, 2, 11, 3, 'confirmada'),
(68, 13, 11, 24, 'confirmada'),
(69, 1, 12, 2, 'confirmada'),
(70, 9, 12, 13, 'confirmada'),
(71, 10, 12, 15, 'confirmada'),
(72, 3, 12, 4, 'confirmada'),
(73, 4, 12, 6, 'confirmada'),
(74, 17, 12, 23, 'confirmada'),
(75, 15, 12, 20, 'confirmada'),
(76, 2, 13, 3, 'confirmada'),
(77, 4, 13, 6, 'confirmada'),
(78, 6, 13, 9, 'confirmada'),
(79, 13, 13, 24, 'confirmada'),
(80, 17, 13, 23, 'cancelada'),
(81, 5, 13, 8, 'confirmada'),
(82, 7, 14, 11, 'confirmada'),
(83, 8, 14, 12, 'confirmada'),
(84, 11, 14, 17, 'confirmada'),
(85, 16, 14, 21, 'confirmada'),
(86, 12, 15, 18, 'confirmada'),
(87, 14, 15, 19, 'confirmada'),
(88, 11, 15, 16, 'confirmada'),
(89, 16, 16, 22, 'confirmada'),
(90, 9, 16, 13, 'confirmada'),
(91, 19, 17, NULL, 'confirmada'),
(92, 9, 18, 13, 'confirmada'),
(93, 1, 18, 2, 'confirmada'),
(94, 10, 18, 15, 'confirmada'),
(95, 4, 18, 6, 'confirmada'),
(96, 13, 18, 24, 'confirmada'),
(97, 3, 18, 5, 'confirmada'),
(98, 6, 18, 9, 'cancelada'),
(99, 1, 19, NULL, 'Confirmada'),
(100, 20, 20, NULL, 'Confirmada'),
(101, 20, 21, NULL, 'Confirmada'),
(102, 20, 22, NULL, 'Confirmada'),
(103, 20, 23, NULL, 'confirmada'),
(104, 20, 24, NULL, 'confirmada'),
(105, 20, 25, NULL, 'confirmada'),
(106, 20, 26, NULL, 'confirmada'),
(107, 20, 27, NULL, 'confirmada'),
(108, 20, 28, NULL, 'confirmada'),
(109, 20, 29, NULL, 'confirmada'),
(110, 20, 30, NULL, 'confirmada'),
(111, 20, 31, NULL, 'confirmada'),
(112, 20, 32, NULL, 'confirmada'),
(113, 20, 33, NULL, 'confirmada'),
(114, 20, 34, NULL, 'confirmada'),
(115, 20, 35, NULL, 'confirmada'),
(116, 20, 36, NULL, 'confirmada'),
(117, 20, 37, NULL, 'confirmada'),
(118, 20, 38, NULL, 'confirmada'),
(119, 26, 38, 34, 'confirmada'),
(121, 20, 39, NULL, 'confirmada'),
(122, 20, 40, NULL, 'confirmada'),
(123, 27, 40, 35, 'confirmada'),
(127, 27, 41, NULL, 'confirmada'),
(128, 20, 41, 32, 'confirmada'),
(129, 28, 40, 36, 'confirmada'),
(131, 20, 42, NULL, 'confirmada'),
(132, 28, 42, 36, 'confirmada'),
(133, 20, 43, NULL, 'confirmada'),
(134, 28, 44, NULL, 'confirmada'),
(135, 20, 44, 31, 'confirmada'),
(136, 28, 45, NULL, 'confirmada'),
(137, 20, 45, 32, 'confirmada'),
(138, 20, 46, NULL, 'confirmada'),
(139, 28, 46, 36, 'cancelada'),
(141, 20, 47, NULL, 'confirmada'),
(142, 28, 48, NULL, 'confirmada'),
(143, 28, 49, NULL, 'confirmada'),
(144, 28, 50, NULL, 'confirmada');

-- --------------------------------------------------------

--
-- Estrutura da tabela `participacao`
--

CREATE TABLE `participacao` (
  `par_id` int NOT NULL,
  `par_edi_id` int NOT NULL,
  `par_uti_id` int NOT NULL,
  `par_tpa_id` int NOT NULL,
  `par_vei_id` int DEFAULT NULL,
  `par_estado` varchar(10) NOT NULL DEFAULT 'confirmada',
  `par_data_inscricao` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `participacao`
--

INSERT INTO `participacao` (`par_id`, `par_edi_id`, `par_uti_id`, `par_tpa_id`, `par_vei_id`, `par_estado`, `par_data_inscricao`) VALUES
(1, 1, 5, 1, 7, 'confirmada', '2025-08-28 18:41:00'),
(2, 1, 2, 2, 3, 'confirmada', '2025-08-31 10:41:00'),
(3, 1, 4, 2, 6, 'confirmada', '2025-09-02 22:18:00'),
(4, 1, 6, 2, 9, 'confirmada', '2025-09-05 19:26:00'),
(5, 1, 1, 2, 2, 'confirmada', '2025-09-07 12:09:00'),
(6, 1, 3, 2, 4, 'cancelada', '2025-09-10 20:52:00'),
(7, 2, 7, 1, 10, 'confirmada', '2025-09-10 21:16:00'),
(8, 2, 8, 2, 12, 'confirmada', '2025-09-15 12:09:00'),
(9, 2, 5, 2, 7, 'confirmada', '2025-09-19 20:52:00'),
(10, 2, 11, 2, 17, 'confirmada', '2025-09-24 08:37:00'),
(11, 2, 2, 2, 3, 'confirmada', '2025-09-28 17:14:00'),
(12, 3, 1, 1, 1, 'confirmada', '2025-10-20 12:06:00'),
(13, 3, 9, 2, 13, 'confirmada', '2025-10-22 17:14:00'),
(14, 3, 10, 2, 15, 'confirmada', '2025-10-24 23:02:00'),
(15, 3, 3, 2, 5, 'confirmada', '2025-10-26 11:28:00'),
(16, 3, 4, 2, 6, 'confirmada', '2025-10-29 16:55:00'),
(17, 3, 13, 2, 24, 'confirmada', '2025-10-31 09:12:00'),
(18, 3, 2, 2, 3, 'cancelada', '2025-11-02 13:47:00'),
(19, 3, 6, 2, 9, 'confirmada', '2025-11-04 18:05:00'),
(20, 4, 11, 1, 17, 'confirmada', '2026-02-25 19:31:00'),
(21, 4, 7, 2, 11, 'confirmada', '2026-03-03 16:55:00'),
(22, 4, 8, 2, 12, 'confirmada', '2026-03-08 09:12:00'),
(23, 4, 14, 2, 19, 'confirmada', '2026-03-14 13:47:00'),
(24, 5, 3, 1, 4, 'confirmada', '2026-03-15 10:51:00'),
(25, 5, 9, 2, 14, 'confirmada', '2026-03-19 18:05:00'),
(26, 5, 7, 2, 11, 'confirmada', '2026-03-24 21:33:00'),
(27, 5, 11, 2, 16, 'confirmada', '2026-03-28 10:41:00'),
(28, 5, 1, 2, 1, 'confirmada', '2026-04-02 22:18:00'),
(29, 5, 12, 3, 16, 'confirmada', '2026-04-06 19:26:00'),
(30, 5, 14, 2, 19, 'cancelada', '2026-04-11 12:09:00'),
(31, 6, 4, 1, 6, 'confirmada', '2026-04-20 22:11:00'),
(32, 6, 10, 2, 15, 'confirmada', '2026-04-23 22:18:00'),
(33, 6, 15, 2, 20, 'confirmada', '2026-04-26 19:26:00'),
(34, 6, 5, 2, 7, 'confirmada', '2026-04-29 12:09:00'),
(35, 6, 1, 2, 2, 'confirmada', '2026-05-02 20:52:00'),
(36, 6, 16, 2, 22, 'confirmada', '2026-05-05 08:37:00'),
(37, 6, 9, 2, 13, 'cancelada', '2026-05-08 17:14:00'),
(38, 6, 2, 3, 7, 'confirmada', '2026-05-10 23:02:00'),
(39, 7, 11, 1, 17, 'confirmada', '2026-05-25 17:46:00'),
(40, 7, 14, 2, 19, 'confirmada', '2026-05-29 20:52:00'),
(41, 7, 12, 2, 18, 'confirmada', '2026-06-01 08:37:00'),
(42, 7, 3, 2, 5, 'confirmada', '2026-06-04 17:14:00'),
(43, 7, 8, 2, 12, 'confirmada', '2026-06-08 23:02:00'),
(44, 8, 11, 1, 17, 'confirmada', '2026-05-30 11:01:00'),
(45, 8, 7, 2, 10, 'confirmada', '2026-06-04 23:02:00'),
(46, 8, 8, 2, 37, 'confirmada', '2026-06-09 11:28:00'),
(47, 8, 14, 3, 17, 'confirmada', '2026-06-14 16:55:00'),
(48, 8, 15, 2, 20, 'confirmada', '2026-06-19 09:12:00'),
(49, 9, 9, 1, 13, 'confirmada', '2026-06-01 09:31:00'),
(50, 9, 1, 2, 2, 'confirmada', '2026-06-04 09:12:00'),
(51, 9, 5, 2, 7, 'confirmada', '2026-06-07 13:47:00'),
(52, 9, 7, 2, 10, 'confirmada', '2026-06-11 18:05:00'),
(53, 9, 10, 2, 15, 'confirmada', '2026-06-14 21:33:00'),
(54, 9, 16, 2, 21, 'confirmada', '2026-06-17 10:41:00'),
(55, 9, 15, 2, 20, 'confirmada', '2026-06-21 22:18:00'),
(56, 9, 4, 2, 6, 'confirmada', '2026-06-24 19:26:00'),
(57, 9, 2, 2, 3, 'confirmada', '2026-06-27 12:09:00'),
(58, 9, 13, 2, 24, 'confirmada', '2026-06-30 20:52:00'),
(59, 9, 6, 2, 9, 'cancelada', '2026-07-04 08:37:00'),
(60, 10, 8, 1, 37, 'confirmada', '2026-08-30 20:01:00'),
(61, 10, 7, 2, 10, 'confirmada', '2026-09-03 21:33:00'),
(62, 10, 11, 2, 17, 'confirmada', '2026-09-07 10:41:00'),
(63, 10, 5, 2, 8, 'confirmada', '2026-09-10 22:18:00'),
(64, 10, 6, 3, 37, 'confirmada', '2026-09-14 19:26:00'),
(65, 11, 14, 1, 19, 'confirmada', '2026-10-01 11:21:00'),
(66, 11, 1, 2, 1, 'confirmada', '2026-10-04 19:26:00'),
(67, 11, 9, 2, 14, 'confirmada', '2026-10-06 12:09:00'),
(68, 11, 16, 2, 22, 'confirmada', '2026-10-09 20:52:00'),
(69, 11, 17, 2, 23, 'confirmada', '2026-10-11 08:37:00'),
(70, 11, 6, 2, 9, 'confirmada', '2026-10-14 17:14:00'),
(71, 11, 13, 2, 24, 'confirmada', '2026-10-16 23:02:00'),
(72, 11, 2, 2, 3, 'cancelada', '2026-10-19 11:28:00'),
(73, 12, 1, 1, 2, 'confirmada', '2026-10-28 09:11:00'),
(74, 12, 9, 2, 13, 'confirmada', '2026-10-30 08:37:00'),
(75, 12, 10, 2, 15, 'confirmada', '2026-11-01 17:14:00'),
(76, 12, 3, 2, 4, 'confirmada', '2026-11-03 23:02:00'),
(77, 12, 4, 2, 6, 'confirmada', '2026-11-05 11:28:00'),
(78, 12, 17, 2, 23, 'confirmada', '2026-11-07 16:55:00'),
(79, 12, 15, 2, 20, 'confirmada', '2026-11-09 09:12:00'),
(80, 12, 19, 3, 2, 'confirmada', '2026-11-11 13:47:00'),
(81, 13, 2, 1, 3, 'confirmada', '2026-10-30 20:31:00'),
(82, 13, 4, 2, 6, 'confirmada', '2026-11-01 11:28:00'),
(83, 13, 6, 2, 9, 'confirmada', '2026-11-04 16:55:00'),
(84, 13, 13, 2, 24, 'confirmada', '2026-11-06 09:12:00'),
(85, 13, 17, 2, 23, 'cancelada', '2026-11-08 13:47:00'),
(86, 13, 5, 2, 8, 'confirmada', '2026-11-10 18:05:00'),
(87, 14, 9, 1, 13, 'confirmada', '2026-10-31 10:56:00'),
(88, 14, 1, 2, 2, 'confirmada', '2026-11-01 13:47:00'),
(89, 14, 10, 2, 15, 'confirmada', '2026-11-02 18:05:00'),
(90, 14, 4, 2, 6, 'confirmada', '2026-11-02 21:33:00'),
(91, 14, 13, 2, 24, 'confirmada', '2026-11-03 10:41:00'),
(92, 14, 3, 2, 5, 'confirmada', '2026-11-04 22:18:00'),
(93, 14, 18, 3, 5, 'confirmada', '2026-11-05 19:26:00'),
(94, 14, 6, 2, 9, 'cancelada', '2026-11-06 12:09:00'),
(95, 15, 7, 1, 11, 'confirmada', '2026-11-01 18:01:00'),
(96, 15, 8, 2, 12, 'confirmada', '2026-11-08 10:41:00'),
(97, 15, 11, 2, 17, 'confirmada', '2026-11-14 22:18:00'),
(98, 15, 16, 2, 21, 'confirmada', '2026-11-21 19:26:00'),
(99, 15, 14, 3, 17, 'confirmada', '2026-11-28 12:09:00'),
(100, 16, 12, 1, 18, 'confirmada', '2026-11-02 13:26:00'),
(101, 16, 14, 2, 19, 'confirmada', '2026-11-08 12:09:00'),
(102, 16, 11, 2, 16, 'confirmada', '2026-11-14 20:52:00'),
(103, 17, 16, 1, 22, 'confirmada', '2026-11-03 21:41:00'),
(104, 17, 9, 2, 13, 'confirmada', '2026-11-20 17:14:00'),
(105, 18, 19, 1, NULL, 'confirmada', '2026-11-05 22:16:00'),
(106, 19, 6, 1, 9, 'confirmada', '2026-11-10 15:01:00'),
(107, 19, 2, 2, 3, 'confirmada', '2026-11-20 18:05:00'),
(108, 19, 13, 2, 24, 'confirmada', '2026-11-29 21:33:00'),
(109, 20, 1, 1, 2, 'confirmada', '2026-11-20 09:01:00'),
(110, 20, 9, 2, 13, 'confirmada', '2026-11-22 22:18:00'),
(111, 20, 10, 2, 15, 'confirmada', '2026-11-25 19:26:00'),
(112, 20, 3, 2, 4, 'confirmada', '2026-11-27 12:09:00'),
(113, 20, 4, 2, 6, 'confirmada', '2026-11-30 20:52:00'),
(114, 20, 17, 2, 23, 'confirmada', '2026-12-02 08:37:00'),
(115, 20, 15, 2, 20, 'cancelada', '2026-12-04 17:14:00'),
(116, 20, 18, 3, 4, 'confirmada', '2026-12-07 23:02:00'),
(117, 21, 3, 1, 4, 'confirmada', '2026-11-25 10:31:00'),
(118, 21, 9, 2, 14, 'confirmada', '2026-11-28 20:52:00'),
(119, 21, 7, 2, 11, 'confirmada', '2026-12-01 08:37:00'),
(120, 21, 11, 2, 16, 'confirmada', '2026-12-04 17:14:00'),
(121, 21, 12, 3, 16, 'confirmada', '2026-12-07 23:02:00'),
(122, 22, 2, 1, 3, 'confirmada', '2026-11-28 19:01:00'),
(123, 22, 18, 3, 3, 'confirmada', '2026-11-30 23:02:00'),
(124, 22, 6, 2, 9, 'confirmada', '2026-12-02 11:28:00'),
(125, 22, 5, 2, 8, 'cancelada', '2026-12-03 16:55:00'),
(126, 22, 19, 3, 9, 'confirmada', '2026-12-05 09:12:00'),
(127, 22, 4, 2, 6, 'confirmada', '2026-12-07 13:47:00'),
(128, 22, 13, 2, 24, 'confirmada', '2026-12-08 18:05:00'),
(129, 23, 5, 1, 8, 'confirmada', '2026-11-30 20:01:00'),
(130, 23, 2, 2, 3, 'confirmada', '2026-12-02 09:12:00'),
(131, 23, 4, 2, 6, 'confirmada', '2026-12-03 13:47:00'),
(132, 23, 13, 2, 24, 'confirmada', '2026-12-05 18:05:00'),
(133, 23, 19, 3, 24, 'confirmada', '2026-12-06 21:33:00'),
(134, 23, 17, 2, 23, 'confirmada', '2026-12-07 10:41:00'),
(135, 23, 6, 2, 9, 'confirmada', '2026-12-09 22:18:00'),
(136, 24, 6, 1, 9, 'confirmada', NULL),
(137, 24, 2, 2, 3, 'confirmada', NULL),
(138, 24, 13, 2, 24, 'confirmada', NULL),
(139, 25, 9, 1, 13, 'confirmada', NULL),
(140, 25, 1, 2, 2, 'confirmada', NULL),
(141, 25, 10, 2, 15, 'confirmada', NULL),
(142, 25, 4, 2, 6, 'confirmada', NULL),
(143, 25, 13, 2, 24, 'confirmada', NULL),
(144, 25, 3, 2, 5, 'confirmada', NULL),
(145, 25, 6, 2, 9, 'cancelada', NULL),
(146, 26, 1, 1, NULL, 'confirmada', NULL),
(147, 27, 20, 1, NULL, 'confirmada', NULL),
(148, 28, 20, 1, NULL, 'confirmada', NULL),
(149, 29, 20, 1, NULL, 'confirmada', NULL),
(150, 30, 20, 1, NULL, 'confirmada', NULL),
(151, 31, 20, 1, NULL, 'confirmada', NULL),
(152, 32, 20, 1, NULL, 'confirmada', NULL),
(153, 33, 20, 1, NULL, 'confirmada', NULL),
(154, 34, 20, 1, NULL, 'confirmada', NULL),
(155, 35, 20, 1, NULL, 'confirmada', NULL),
(156, 36, 20, 1, NULL, 'confirmada', NULL),
(157, 37, 20, 1, NULL, 'confirmada', NULL),
(158, 38, 20, 1, NULL, 'confirmada', NULL),
(159, 39, 20, 1, NULL, 'confirmada', NULL),
(160, 40, 20, 1, NULL, 'confirmada', NULL),
(161, 41, 20, 1, NULL, 'confirmada', NULL),
(162, 42, 20, 1, NULL, 'confirmada', NULL),
(163, 43, 20, 1, NULL, 'confirmada', NULL),
(164, 44, 20, 1, NULL, 'confirmada', NULL),
(165, 45, 20, 1, NULL, 'confirmada', NULL),
(166, 45, 26, 2, 34, 'confirmada', NULL),
(167, 46, 20, 1, NULL, 'confirmada', NULL),
(168, 47, 20, 1, NULL, 'confirmada', NULL),
(169, 47, 27, 2, 35, 'confirmada', NULL),
(170, 48, 27, 1, NULL, 'confirmada', NULL),
(171, 48, 20, 2, 32, 'confirmada', NULL),
(172, 47, 28, 2, 36, 'confirmada', NULL),
(173, 49, 20, 1, NULL, 'confirmada', NULL),
(174, 49, 28, 2, 36, 'confirmada', NULL),
(175, 50, 20, 1, NULL, 'confirmada', NULL),
(176, 51, 28, 1, NULL, 'confirmada', NULL),
(177, 51, 20, 2, 31, 'confirmada', NULL),
(178, 52, 28, 1, NULL, 'confirmada', NULL),
(179, 52, 20, 2, 32, 'confirmada', NULL),
(180, 53, 20, 1, NULL, 'confirmada', NULL),
(181, 53, 28, 2, 36, 'cancelada', NULL),
(182, 54, 20, 1, NULL, 'confirmada', NULL),
(183, 55, 28, 1, NULL, 'confirmada', NULL),
(184, 56, 28, 1, NULL, 'confirmada', NULL),
(185, 57, 28, 1, NULL, 'confirmada', NULL),
(186, 58, 20, 1, NULL, 'confirmada', '2026-12-07 15:15:22'),
(187, 59, 20, 1, NULL, 'confirmada', '2026-12-07 15:16:53'),
(188, 60, 20, 1, NULL, 'confirmada', '2026-12-07 16:04:59'),
(189, 61, 20, 1, NULL, 'confirmada', '2026-12-08 20:23:04'),
(190, 61, 29, 2, 40, 'confirmada', '2026-12-08 20:24:19'),
(192, 62, 29, 1, NULL, 'confirmada', '2026-12-08 20:37:54');

-- --------------------------------------------------------

--
-- Estrutura da tabela `passeio`
--

CREATE TABLE `passeio` (
  `pas_id` int NOT NULL,
  `pas_uti_id` int NOT NULL,
  `pas_nome` varchar(60) NOT NULL,
  `pas_descricao` varchar(500) DEFAULT NULL,
  `pas_partida` varchar(80) NOT NULL,
  `pas_destino` varchar(80) NOT NULL,
  `pas_data_hora` datetime NOT NULL,
  `pas_limite_participantes` int NOT NULL DEFAULT '10',
  `pas_distancia_km` decimal(6,1) DEFAULT NULL,
  `pas_estado` varchar(10) NOT NULL DEFAULT 'agendado',
  `pas_data_criacao` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `pas_data_inicio` datetime DEFAULT NULL,
  `pas_data_fim` datetime DEFAULT NULL,
  `pas_convite_hash` char(64) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `passeio`
--

INSERT INTO `passeio` (`pas_id`, `pas_uti_id`, `pas_nome`, `pas_descricao`, `pas_partida`, `pas_destino`, `pas_data_hora`, `pas_limite_participantes`, `pas_distancia_km`, `pas_estado`, `pas_data_criacao`, `pas_data_inicio`, `pas_data_fim`, `pas_convite_hash`) VALUES
(1, 5, 'Serra de Sintra e Cabo da Roca', 'Subida à Serra de Sintra pela Pena e pela Peninha, com descida até ao Cabo da Roca', 'Sintra', 'Cabo da Roca', '2025-09-14 09:30:00', 12, 35.0, 'terminado', '2025-08-28 18:40:00', '2025-09-14 09:30:00', '2025-09-14 10:58:00', NULL),
(2, 7, 'Estrada N222 - Vale do Douro', 'A famosa N222 entre a Régua e o Pinhão, sempre junto ao rio', 'Peso da Régua', 'Pinhão', '2025-10-05 10:00:00', 10, 27.0, 'terminado', '2025-09-10 21:15:00', '2025-10-05 10:07:00', '2025-10-05 12:40:00', NULL),
(3, 1, 'Arrábida ao pôr do sol', 'Fim de tarde pela estrada da serra, passagem pelo Cabo Espichel jantar de grupo em Sesimbra.', 'Setúbal', 'Sesimbra', '2025-11-08 16:00:00', 15, 32.5, 'terminado', '2025-10-20 12:05:00', '2025-11-08 16:12:00', '2025-11-08 18:45:00', NULL),
(4, 11, 'Rota da Serra da Estrela', 'Travessia da serra de Seia à Covilhã com subida à Torre.', 'Seia', 'Covilhã', '2026-03-22 09:00:00', 8, 49.0, 'cancelado', '2026-02-25 19:30:00', NULL, NULL, NULL),
(5, 3, 'Clássicos no Caramulo', 'Encontro de carros clássicos com visita ao Museu do Caramulo.', 'Viseu', 'Museu do Caramulo', '2026-04-19 10:00:00', 20, 38.0, 'terminado', '2026-03-15 10:50:00', '2026-04-19 10:03:00', '2026-04-19 11:30:00', NULL),
(6, 4, 'Costa Vicentina em duas rodas', 'Passeio de motas pela costa alentejana e vicentina, de Sines até Sagres', 'Sines', 'Sagres', '2026-05-16 08:30:00', 10, 118.0, 'terminado', '2026-04-20 22:10:00', '2026-05-16 08:41:00', '2026-05-16 15:20:00', NULL),
(7, 11, 'Aldeias do Xisto', 'Estradas de montanha na Serra da Lousã com visita às aldeias do Talasnal e do Candal.', 'Lousã', 'Góis', '2026-06-13 09:30:00', 12, 42.0, 'terminado', '2026-05-25 17:45:00', '2026-06-13 09:30:00', '2026-06-13 12:30:00', NULL),
(8, 9, 'Estrada Nacional 2 - Etapa Sul', 'Metade sul da N2, de Abrantes até ao km 738 em Faro. Dia longo: depósito cheio à partida.', 'Abrantes', 'Faro', '2026-07-11 08:00:00', 15, 370.0, 'terminado', '2026-06-01 09:30:00', '2026-07-11 08:05:00', '2026-07-11 18:25:00', NULL),
(9, 8, 'Gerês selvagem', 'Percurso pelo Parque Nacional da Peneda-Gerês até à fronteira da Portela do Homem.', 'Braga', 'Portela do Homem', '2026-09-20 09:00:00', 10, 62.0, 'terminado', '2026-08-30 20:00:00', '2026-09-20 09:18:00', '2026-09-20 12:10:00', NULL),
(10, 14, 'Alentejo: Évora - Monsaraz', 'Planície alentejana até à vila medieval de Monsaraz, com vista sobre o Alqueva.', 'Évora', 'Monsaraz', '2026-10-24 10:00:00', 12, 52.0, 'terminado', '2026-10-01 11:20:00', '2026-10-24 10:00:00', '2026-10-24 11:40:00', NULL),
(11, 6, 'Marginal ao pôr do sol', 'Passeio calmo pela Marginal, de Belém a Cascais, ao fim da tarde.', 'Belém', 'Cascais', '2026-11-28 17:30:00', 6, 25.0, 'cancelado', '2026-10-25 15:00:00', NULL, NULL, NULL),
(12, 1, 'Passeio à Arrábida', 'Passeio de carros e motas pela serra.', 'Setúbal', 'Portinho da Arrábida', '2026-11-15 10:00:00', 15, 18.5, 'agendado', '2026-10-28 09:10:00', NULL, NULL, NULL),
(13, 2, 'Tour noturno de Lisboa', NULL, 'Parque das Nações', 'Belém', '2026-11-13 21:00:00', 5, 14.0, 'agendado', '2026-10-30 20:30:00', NULL, NULL, NULL),
(14, 7, 'Feriado no Douro', 'Passeio de feriado do Porto até à Régua pela margem do rio, com almoço de grupo.', 'Porto', 'Peso da Régua', '2026-12-08 09:00:00', 12, 125.0, 'agendado', '2026-11-01 18:00:00', NULL, NULL, NULL),
(15, 12, 'Lagoa de Óbidos e Nazaré', 'Da vila de Óbidos à Nazaré pela costa, com paragens na Foz do Arelho e em São Martinho do Porto.', 'Óbidos', 'Nazaré', '2026-11-22 09:30:00', 10, 45.0, 'agendado', '2026-11-02 13:25:00', NULL, NULL, NULL),
(16, 16, 'Serra do Caldeirão pela N2', 'Primeiro passeio do ano: as curvas da N2 na Serra do Caldeirão, de Loulé a Almodôvar.', 'Loulé', 'Almodôvar', '2027-01-10 09:00:00', 10, 64.0, 'agendado', '2026-11-03 21:40:00', NULL, NULL, NULL),
(17, 19, 'Serra de Montejunto', NULL, 'Lisboa', 'Serra de Montejunto', '2027-02-14 10:00:00', 8, NULL, 'agendado', '2026-11-05 22:15:00', NULL, NULL, NULL),
(18, 9, 'Sábado na Arrábida', 'Volta à serra num sábado à tarde, com paragens na Figueirinha, no Portinho e no miradouro do Convento, e chegada a Sesimbra ao pôr do sol.', 'Setúbal', 'Sesimbra', '2026-11-07 15:30:00', 10, 38.0, 'emCurso', '2026-10-31 10:55:00', '2026-11-07 15:36:00', NULL, NULL),
(19, 1, 'a', 'b', 'c', 'd', '2026-11-08 14:25:00', 10, NULL, 'agendado', '2026-11-08 13:17:27', NULL, NULL, NULL),
(20, 20, 'teste', 'teste ridesync', 'lisboa', 'Belem', '2026-11-08 23:30:00', 10, NULL, 'terminado', '2026-11-08 22:13:43', '2026-11-12 14:54:41', '2026-11-12 14:54:45', NULL),
(21, 20, 'teste1', 'teste1', 'lisboa', 'algarve', '2026-11-12 18:54:00', 10, NULL, 'terminado', '2026-11-12 14:54:26', '2026-11-16 14:39:27', '2026-11-16 14:39:42', NULL),
(22, 20, 'teste2', 'teste2loc', 'lisboa', 'algarve', '2026-11-16 20:38:00', 10, NULL, 'terminado', '2026-11-16 14:38:47', '2026-11-16 14:43:46', '2026-11-16 14:49:38', NULL),
(23, 20, 'teste3', 'teste3', 'lisboa', 'viseu', '2026-11-17 18:02:00', 10, NULL, 'terminado', '2026-11-17 15:02:19', '2026-11-17 17:03:39', '2026-11-17 17:05:28', NULL),
(24, 20, 'Tese', 'Gchgycyfy', 'A', 'B', '2026-11-17 22:42:00', 10, NULL, 'terminado', '2026-11-17 17:42:26', '2026-11-17 17:42:42', '2026-11-17 17:43:29', NULL),
(25, 20, 'Teste5', 'Teste5', 'Lisboa', 'Sintra', '2026-11-17 20:04:00', 10, NULL, 'terminado', '2026-11-17 18:04:34', '2026-11-17 18:05:12', '2026-11-17 18:05:43', NULL),
(26, 20, 'Casa IADE', 'Casa Iade', 'Rua António Quadros, lisboa', 'IADE', '2026-11-20 14:00:00', 10, NULL, 'terminado', '2026-11-19 16:39:05', '2026-11-19 16:39:14', '2026-11-19 16:41:08', NULL),
(27, 20, 'Lisboa - Portimão', 'lisboa portimao', 'Lisboa', 'Portimão', '2026-11-20 16:40:00', 10, NULL, 'terminado', '2026-11-19 16:40:26', '2026-11-19 16:41:17', '2026-11-19 16:45:47', NULL),
(28, 20, 'moscavide montijo', 'moscavide ate montijo', 'Avenida de Moscavide', 'Montijo', '2026-11-19 20:46:00', 10, NULL, 'terminado', '2026-11-19 16:46:29', '2026-11-19 16:46:54', '2026-11-19 16:51:52', NULL),
(29, 20, 'moscavide telheiras', 'aaa', 'avenida de moscavide', 'Rua António Quadros, Lisboa', '2026-11-19 18:52:00', 10, NULL, 'terminado', '2026-11-19 16:52:34', '2026-11-19 16:52:56', '2026-11-19 16:59:28', NULL),
(30, 20, 'jk', 'jk', 'IADE', 'Rua António Quadros 9', '2026-11-19 19:54:00', 10, NULL, 'terminado', '2026-11-19 16:54:45', '2026-11-19 17:05:04', '2026-11-19 17:10:15', NULL),
(31, 20, 'Moscavide Cabo da roca', 'Moscavide Cabo da roca', 'Lidl Moscavide', 'Cabo da Roca', '2026-11-19 18:30:00', 10, NULL, 'terminado', '2026-11-19 17:18:37', '2026-11-19 17:18:46', '2026-11-19 17:30:42', NULL),
(32, 20, 'Moscavide Freeport', '', 'Avenida De Moscavide', 'Freeport', '2026-11-20 16:36:00', 10, NULL, 'terminado', '2026-11-20 15:36:49', '2026-11-20 15:37:13', '2026-11-20 15:43:19', NULL),
(33, 20, 'teste6', 'telheiras alvalade', 'Telheiras', 'Alvalade', '2026-11-24 17:34:00', 10, NULL, 'terminado', '2026-11-24 15:34:31', '2026-11-24 15:34:43', '2026-11-25 15:16:28', NULL),
(34, 20, 'teste7', 'teste7', 'telheiras', 'Costa da caparica', '2026-11-30 18:30:00', 10, NULL, 'terminado', '2026-11-25 15:15:14', '2026-11-25 15:15:26', '2026-11-25 15:39:33', NULL),
(35, 20, 'teste8', 'teste8', 'telheiras', 'cascais', '2026-11-26 15:44:00', 10, NULL, 'emCurso', '2026-11-25 15:44:24', '2026-11-25 15:44:55', NULL, NULL),
(36, 20, 'teste9', 'teste9', 'Telheiras', 'Cabo da roca', '2026-12-01 14:05:00', 10, NULL, 'terminado', '2026-12-01 01:05:30', '2026-12-01 01:05:54', '2026-12-01 01:12:58', NULL),
(37, 20, 'teste10', 'teste10', 'Telheiras', 'Cabo da roca', '2026-12-01 13:17:00', 10, NULL, 'terminado', '2026-12-01 01:17:04', '2026-12-01 01:17:17', '2026-12-01 01:23:12', NULL),
(38, 20, 'Teste11', 'Teste11', 'Rua António Quadros, Lisboa', 'Cabo da Roca', '2026-12-02 11:30:00', 10, NULL, 'agendado', '2026-12-01 20:57:17', NULL, NULL, 'c3a10a13371a72348421169560414c62028917aa77843ca53731661d77735b25'),
(39, 20, 'teste12', 'teste12', 'Telheiras', 'Cabo da roca', '2026-12-04 18:02:00', 10, NULL, 'agendado', '2026-12-04 01:02:37', NULL, NULL, '8cc18449b760515f133d53c1e092fd34a749fd7237ac68f003330cd82e25c430'),
(40, 20, 'teste13', '', 'telheiras', 'Cascais', '2026-12-04 14:04:00', 10, NULL, 'emCurso', '2026-12-04 01:04:50', '2026-12-04 16:37:04', NULL, 'a83d0e05406e7235f447bcd256970e8ac17b54c09e16c46c61f76ed78e20213a'),
(41, 27, 'Teste14', '', 'Portimao', 'Vilamoura', '2026-12-26 15:16:00', 10, NULL, 'agendado', '2026-12-04 01:16:08', NULL, NULL, 'fece63304c2ca8f89a38f109765d1e871adb6e45ecc6860c4d78daafdbb7dff1'),
(42, 20, 'teste15', 'teste', 'Telheiras', 'Guincho', '2026-12-04 18:30:00', 10, NULL, 'emCurso', '2026-12-04 17:12:08', '2026-12-04 17:13:03', NULL, 'cd28cbfbc86f414a8ade8377a2f84d4e6008ec7e35cd577438995cb87d093efc'),
(43, 20, 'teste16', 'teste16', 'Estoril', 'Cabo da roca', '2026-12-04 18:46:00', 10, NULL, 'agendado', '2026-12-04 17:46:16', NULL, NULL, NULL),
(44, 28, 'Teste17', '', 'Autódromo Do Estoril', 'Cabo Da Roca', '2026-12-05 18:47:00', 10, NULL, 'terminado', '2026-12-04 17:47:23', '2026-12-04 17:49:53', '2026-12-04 19:53:56', '9367aeeceae5e460330c63f4d40a04f3b68304586475fde8f61dc70249ab724c'),
(45, 28, 'Teste18', 'Teste', 'Autódromo Do Estoril', 'Cabo Da Roca', '2026-12-05 15:50:00', 10, NULL, 'terminado', '2026-12-04 19:50:15', '2026-12-04 19:52:40', '2026-12-04 19:53:37', 'f3febce752016baa7ffd753e49a9bfdf4fd9804c89190bea904bafbe9c135620'),
(46, 20, 'teste19', 'teste19', 'Azeitão', 'Serra da arrabida', '2026-12-05 20:54:00', 10, NULL, 'agendado', '2026-12-04 19:54:47', NULL, NULL, 'bea0dc111fbb8dacaa85d2531ee01233f0e2b47cfde60a82fe14e284bb48b989'),
(47, 20, 't20', 't20', 'Cabo da roca', 'Guicho, Cascais', '2026-12-05 11:00:00', 10, NULL, 'agendado', '2026-12-04 20:06:39', NULL, NULL, NULL),
(48, 28, 'Teste21', 'Teste21', 'Boteco De Alvalade', 'Rua António Quadros 9, Lisboa', '2026-12-04 21:47:00', 10, NULL, 'emCurso', '2026-12-04 20:47:22', '2026-12-04 20:47:37', NULL, NULL),
(49, 28, 'Avenida Rio de j', '', 'Avenida Rio De Janeiro', 'Rua Antonio Quadros 9, Lisboa', '2026-12-04 21:48:00', 10, NULL, 'terminado', '2026-12-04 20:48:24', '2026-12-04 20:48:37', '2026-12-04 20:50:42', NULL),
(50, 28, 'T22', '', 'Inatel, Alvalade', 'Rua Antonio Quadros 9, Lisboa', '2026-12-04 22:51:00', 10, NULL, 'terminado', '2026-12-04 20:51:18', '2026-12-04 20:51:33', '2026-12-04 21:01:33', NULL),
(51, 5, 'Luzes de Natal em Lisboa', 'Volta à noite para ver as luzes de Natal da Avenida da Liberdade e da Baixa, com fim em Belém.', 'Marquês de Pombal', 'Belém', '2026-12-11 21:00:00', 10, 12.0, 'emCurso', '2026-11-30 20:00:00', '2026-12-11 21:05:00', NULL, NULL),
(52, 20, 'teste23', 'aaaa', 'Lidl Moscavide', 'Colombo', '2026-12-07 17:15:00', 10, NULL, 'agendado', '2026-12-07 15:15:22', NULL, NULL, NULL),
(53, 20, 'teste24', 'aaa', 'Lidl Moscavide', 'Centro Comercial Colombo', '2026-12-08 17:16:00', 10, NULL, 'agendado', '2026-12-07 15:16:53', NULL, NULL, NULL),
(54, 20, 'teste', '24', 'Lidl Moscavide', 'Benfica', '2026-12-07 17:04:00', 10, NULL, 'agendado', '2026-12-07 16:04:59', NULL, NULL, NULL),
(55, 20, 'teste26', 'teste26', 'Telheiras', 'Cabo da roca', '2026-12-09 12:30:00', 10, NULL, 'agendado', '2026-12-08 20:23:04', NULL, NULL, NULL),
(56, 29, 'Telheiras corte inglês', '', 'Rua Antonio Quadros', 'El corte Inglês', '2026-12-09 16:37:00', 10, NULL, 'agendado', '2026-12-08 20:37:54', NULL, NULL, NULL);

-- --------------------------------------------------------

--
-- Estrutura da tabela `passeio_ponto_interesse`
--

CREATE TABLE `passeio_ponto_interesse` (
  `ppi_id` int NOT NULL,
  `ppi_pas_id` int NOT NULL,
  `ppi_pin_id` int NOT NULL,
  `ppi_ordem` int NOT NULL,
  `ppi_paragem_min` int DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `passeio_ponto_interesse`
--

INSERT INTO `passeio_ponto_interesse` (`ppi_id`, `ppi_pas_id`, `ppi_pin_id`, `ppi_ordem`, `ppi_paragem_min`) VALUES
(1, 1, 1, 1, 15),
(2, 1, 2, 2, 20),
(3, 1, 3, 3, 30),
(4, 2, 4, 1, 15),
(5, 2, 5, 2, 60),
(6, 3, 6, 1, 10),
(7, 3, 7, 2, 20),
(8, 3, 8, 3, 15),
(9, 3, 9, 4, 40),
(10, 4, 10, 1, 15),
(11, 4, 11, 2, 30),
(12, 5, 12, 1, 120),
(13, 6, 13, 1, 30),
(14, 6, 14, 2, 20),
(15, 6, 15, 3, 75),
(16, 6, 16, 4, 30),
(17, 7, 17, 1, 45),
(18, 7, 18, 2, 30),
(19, 8, 19, 1, 15),
(20, 8, 20, 2, 20),
(21, 8, 21, 3, 90),
(22, 8, 22, 4, 20),
(23, 8, 23, 5, 20),
(24, 9, 24, 1, 20),
(25, 9, 25, 2, 40),
(26, 10, 26, 1, 20),
(27, 11, 27, 1, 15),
(28, 12, 6, 1, 15),
(29, 12, 7, 2, 20),
(30, 13, 28, 1, 15),
(31, 13, 29, 2, NULL),
(32, 14, 30, 1, 30),
(33, 14, 31, 2, 20),
(34, 15, 32, 1, 20),
(35, 15, 33, 2, 30),
(36, 16, 34, 1, 20),
(37, 16, 35, 2, NULL),
(38, 16, 22, 3, 30),
(39, 51, 36, 1, NULL),
(40, 51, 28, 2, 15),
(41, 51, 37, 3, 15);

-- --------------------------------------------------------

--
-- Estrutura da tabela `ponto_interesse`
--

CREATE TABLE `ponto_interesse` (
  `pin_id` int NOT NULL,
  `pin_nome` varchar(60) NOT NULL,
  `pin_tipo` varchar(30) NOT NULL,
  `pin_localidade` varchar(40) NOT NULL,
  `pin_latitude` decimal(9,6) NOT NULL,
  `pin_longitude` decimal(9,6) NOT NULL,
  `pin_descricao` varchar(200) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `ponto_interesse`
--

INSERT INTO `ponto_interesse` (`pin_id`, `pin_nome`, `pin_tipo`, `pin_localidade`, `pin_latitude`, `pin_longitude`, `pin_descricao`) VALUES
(1, 'Palácio da Pena', 'Monumento', 'Sintra', 38.787600, -9.390600, 'Miradouro junto ao palácio'),
(2, 'Santuário da Peninha', 'Miradouro', 'Sintra', 38.769000, -9.459000, 'Vista sobre a costa de Sintra e Cascais'),
(3, 'Cabo da Roca', 'Miradouro', 'Sintra', 38.780300, -9.498900, 'Ponto mais ocidental da Europa continental'),
(4, 'Folgosa', 'Aldeia', 'Armamar', 41.149700, -7.682600, 'Paragem junto ao rio Douro'),
(5, 'Quinta do Seixo', 'Quinta', 'Tabuaço', 41.166000, -7.565000, 'Prova de vinhos (os condutores só provam)'),
(6, 'Praia da Figueirinha', 'Praia', 'Setúbal', 38.487700, -8.942500, NULL),
(7, 'Miradouro do Portinho da Arrábida', 'Miradouro', 'Setúbal', 38.483000, -8.977000, 'Vista sobre o Portinho e a baía de Setúbal'),
(8, 'Convento da Arrábida', 'Monumento', 'Setúbal', 38.487000, -8.990000, 'Convento do século XVI na encosta da serra'),
(9, 'Cabo Espichel', 'Miradouro', 'Sesimbra', 38.414000, -9.216000, 'Santuário e falésias sobre o mar'),
(10, 'Lagoa Comprida', 'Lagoa', 'Seia', 40.364000, -7.644000, NULL),
(11, 'Torre', 'Miradouro', 'Seia', 40.321500, -7.612600, 'Ponto mais alto de Portugal continental (1993 m)'),
(12, 'Museu do Caramulo', 'Museu', 'Tondela', 40.567000, -8.168000, 'Coleção de automóveis e motos clássicas'),
(13, 'Vila Nova de Milfontes', 'Café', 'Odemira', 37.724000, -8.783000, 'Café junto ao rio Mira'),
(14, 'Odeceixe', 'Praia', 'Aljezur', 37.433000, -8.770000, NULL),
(15, 'Aljezur', 'Restaurante', 'Aljezur', 37.318000, -8.803000, 'Almoço de grupo'),
(16, 'Cabo de São Vicente', 'Miradouro', 'Vila do Bispo', 37.023000, -8.996000, 'Farol e falésias no extremo sudoeste'),
(17, 'Talasnal', 'Aldeia', 'Lousã', 40.091500, -8.217200, 'Aldeia do Xisto'),
(18, 'Candal', 'Aldeia', 'Lousã', 40.080000, -8.198000, 'Aldeia do Xisto'),
(19, 'Ponte de Sor', 'Bomba de gasolina', 'Ponte de Sor', 39.250000, -8.010000, NULL),
(20, 'Montemor-o-Novo', 'Café', 'Montemor-o-Novo', 38.648000, -8.216000, NULL),
(21, 'Ferreira do Alentejo', 'Restaurante', 'Ferreira do Alentejo', 38.059000, -8.115000, 'Almoço de grupo'),
(22, 'Almodôvar', 'Bomba de gasolina', 'Almodôvar', 37.511000, -8.060000, NULL),
(23, 'São Brás de Alportel', 'Café', 'São Brás de Alportel', 37.153000, -7.888000, NULL),
(24, 'Miradouro da Pedra Bela', 'Miradouro', 'Terras de Bouro', 41.734200, -8.149700, 'Vista sobre a albufeira da Caniçada'),
(25, 'Cascata do Arado', 'Cascata', 'Terras de Bouro', 41.730000, -8.129000, NULL),
(26, 'Reguengos de Monsaraz', 'Café', 'Reguengos de Monsaraz', 38.425000, -7.534000, NULL),
(27, 'Forte de São Julião da Barra', 'Monumento', 'Oeiras', 38.676000, -9.324000, NULL),
(28, 'Praça do Comércio', 'Monumento', 'Lisboa', 38.707600, -9.136500, NULL),
(29, 'Miradouro de Santa Catarina', 'Miradouro', 'Lisboa', 38.709600, -9.147500, 'Vista sobre o Tejo e a Ponte 25 de Abril'),
(30, 'Amarante', 'Café', 'Amarante', 41.270000, -8.082000, 'Doces conventuais junto à ponte'),
(31, 'Miradouro de São Leonardo de Galafura', 'Miradouro', 'Peso da Régua', 41.183000, -7.733000, 'Vista sobre o vale do Douro'),
(32, 'Foz do Arelho', 'Praia', 'Caldas da Rainha', 39.433000, -9.228000, NULL),
(33, 'São Martinho do Porto', 'Praia', 'Alcobaça', 39.513000, -9.136000, NULL),
(34, 'Barranco Velho', 'Café', 'Loulé', 37.235000, -7.933000, NULL),
(35, 'Ameixial', 'Aldeia', 'Loulé', 37.364000, -7.985000, NULL),
(36, 'Avenida da Liberdade', 'Avenida', 'Lisboa', 38.719500, -9.144500, 'Iluminação de Natal'),
(37, 'Torre de Belém', 'Monumento', 'Lisboa', 38.691600, -9.215900, NULL),
(38, 'Miradouro da Serra de Montejunto', 'Miradouro', 'Cadaval', 39.175000, -9.050000, NULL);

-- --------------------------------------------------------

--
-- Estrutura da tabela `recuperacao_password`
--

CREATE TABLE `recuperacao_password` (
  `rec_id` int NOT NULL,
  `rec_uti_id` int NOT NULL,
  `rec_codigo_hash` varchar(255) NOT NULL,
  `rec_token_hash` char(64) DEFAULT NULL,
  `rec_tentativas` int NOT NULL DEFAULT '0',
  `rec_data_criacao` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `rec_data_expiracao` datetime NOT NULL,
  `rec_data_codigo_verificado` datetime DEFAULT NULL,
  `rec_data_utilizacao` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `recuperacao_password`
--

INSERT INTO `recuperacao_password` (`rec_id`, `rec_uti_id`, `rec_codigo_hash`, `rec_token_hash`, `rec_tentativas`, `rec_data_criacao`, `rec_data_expiracao`, `rec_data_codigo_verificado`, `rec_data_utilizacao`) VALUES
(1, 29, '$2b$10$Me8ccyEw3nVlU2KpbdRm/.JE7AK.buSTRuFBl.3MkexRHI960wDa2', NULL, 0, '2026-12-08 18:21:11', '2026-12-08 18:36:11', NULL, '2026-12-08 18:29:30'),
(2, 29, '$2b$10$vw/qC09Xh/IuXX7zPuhqPuLGEh/lxNYN2qBa8n..Ssbcv0q8wyzLu', NULL, 0, '2026-12-08 18:29:30', '2026-12-08 18:44:30', NULL, '2026-12-08 18:37:21'),
(3, 29, '$2b$10$7aL6YiubN0Ei54uEdgXNk.57mYXAeCJJi3JW786nCFdgw.AHnn1Py', 'a230aaf7fbe2d44edf9146b2c65659f0d1547da6944fff9ad92020229a30c085', 1, '2026-12-08 18:37:21', '2026-12-08 18:48:15', '2026-12-08 18:38:15', '2026-12-08 18:38:32');

-- --------------------------------------------------------

--
-- Estrutura da tabela `staff`
--

CREATE TABLE `staff` (
  `sta_id` int NOT NULL,
  `sta_uti_id` int NOT NULL,
  `sta_data_inicio` date NOT NULL,
  `sta_observacoes` varchar(100) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `staff`
--

INSERT INTO `staff` (`sta_id`, `sta_uti_id`, `sta_data_inicio`, `sta_observacoes`) VALUES
(1, 1, '2025-06-01', 'Conhece bem as estradas da Arrabida'),
(2, 3, '2025-09-01', 'Mecânico de profissão'),
(3, 5, '2025-08-15', NULL),
(4, 7, '2025-09-20', 'Fotógrafo amador'),
(5, 9, '2025-10-10', NULL),
(6, 11, '2026-02-01', 'É medico'),
(7, 10, '2026-05-01', NULL),
(8, 14, '2026-11-20', 'Conhece bem o Alentejo');

-- --------------------------------------------------------

--
-- Estrutura da tabela `staff_edicao`
--

CREATE TABLE `staff_edicao` (
  `sed_id` int NOT NULL,
  `sed_edi_id` int NOT NULL,
  `sed_sta_id` int NOT NULL,
  `sed_fun_id` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `staff_edicao`
--

INSERT INTO `staff_edicao` (`sed_id`, `sed_edi_id`, `sed_sta_id`, `sed_fun_id`) VALUES
(2, 1, 1, 2),
(1, 1, 3, 1),
(4, 2, 3, 2),
(3, 2, 4, 5),
(5, 3, 1, 1),
(6, 3, 2, 4),
(7, 3, 5, 2),
(9, 4, 4, 5),
(8, 4, 6, 1),
(10, 5, 2, 4),
(11, 5, 4, 5),
(12, 5, 6, 6),
(13, 6, 1, 1),
(14, 6, 3, 2),
(15, 6, 7, 3),
(17, 7, 2, 4),
(16, 7, 6, 1),
(20, 8, 4, 5),
(18, 8, 6, 1),
(19, 8, 6, 6),
(24, 9, 1, 3),
(22, 9, 3, 2),
(23, 9, 4, 5),
(21, 9, 5, 1),
(25, 9, 7, 3),
(28, 10, 3, 2),
(26, 10, 4, 5),
(27, 10, 6, 6),
(29, 11, 1, 1),
(30, 11, 5, 2),
(31, 12, 1, 1),
(33, 12, 2, 4),
(32, 12, 5, 2),
(34, 12, 7, 3),
(35, 13, 3, 2),
(37, 14, 1, 2),
(39, 14, 2, 4),
(36, 14, 5, 1),
(38, 14, 7, 3),
(40, 15, 4, 5),
(41, 15, 6, 6),
(42, 16, 6, 1),
(43, 17, 5, 2),
(44, 20, 1, 1),
(46, 20, 2, 4),
(45, 20, 5, 2),
(47, 21, 2, 4),
(48, 21, 4, 5),
(49, 21, 6, 6),
(50, 23, 3, 1);

-- --------------------------------------------------------

--
-- Estrutura da tabela `tipo_participacao`
--

CREATE TABLE `tipo_participacao` (
  `tpa_id` int NOT NULL,
  `tpa_nome` varchar(20) NOT NULL,
  `tpa_descricao` varchar(150) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `tipo_participacao`
--

INSERT INTO `tipo_participacao` (`tpa_id`, `tpa_nome`, `tpa_descricao`) VALUES
(1, 'Organizador', 'Criou a edição e organiza o passeio'),
(2, 'Participante', 'Vai no seu próprio veículo'),
(3, 'Passageiro', 'Vai no veículo de outro participante');

-- --------------------------------------------------------

--
-- Estrutura da tabela `tipo_veiculo`
--

CREATE TABLE `tipo_veiculo` (
  `tve_id` int NOT NULL,
  `tve_nome` varchar(30) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `tipo_veiculo`
--

INSERT INTO `tipo_veiculo` (`tve_id`, `tve_nome`) VALUES
(1, 'Carro'),
(5, 'Enduro'),
(2, 'Mota'),
(3, 'Scooter'),
(4, 'Todo-o-terreno');

-- --------------------------------------------------------

--
-- Estrutura da tabela `utilizador`
--

CREATE TABLE `utilizador` (
  `uti_id` int NOT NULL,
  `uti_nome` varchar(60) NOT NULL,
  `uti_email` varchar(60) NOT NULL,
  `uti_password` varchar(255) NOT NULL,
  `uti_telemovel` varchar(15) DEFAULT NULL,
  `uti_data_nascimento` date DEFAULT NULL,
  `uti_localidade` varchar(40) DEFAULT NULL,
  `uti_data_registo` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `utilizador`
--

INSERT INTO `utilizador` (`uti_id`, `uti_nome`, `uti_email`, `uti_password`, `uti_telemovel`, `uti_data_nascimento`, `uti_localidade`, `uti_data_registo`) VALUES
(1, 'Ricardo Almeida', 'ricardo.almeida@gmail.com', '$2b$10$T2gyJMbWsZ/vrVlQOcjDHelggdg0bJkC7.WQ0/TULqZwvViRqtzv6', '912345678', '1985-04-12', 'Setúbal', '2025-03-02 10:15:00'),
(2, 'Marta Sousa', 'marta.sousa@hotmail.com', '$2b$10$oF3moXBQypnATUslzcZfWOzNOY4oGwvIy73NjQwZMaUGA4MR8b6Eu', '936781234', '1992-09-23', 'Lisboa', '2025-03-05 21:40:00'),
(3, 'João Ferreira', 'joao.ferreira@gmail.com', '$2b$10$GpscOCMXI6GYnSz7FBjcAu4XsXl54jyUqTGeXweLeNdqoGAN57sNa', '961234987', '1978-01-30', 'Almada', '2025-03-10 18:22:00'),
(4, 'Inês Carvalho', 'ines.carvalho@sapo.pt', '$2b$10$EFnn5mkXundEkbVUL9emQOX/tY2pw.51WaJlGSRHoNjd8C/e4.NiK', '917654321', '1996-06-14', 'Lisboa', '2025-04-01 09:05:00'),
(5, 'Pedro Santos', 'pedro.santos@gmail.com', '$2b$10$eRaV96qYCM8J3.gy9jc2yek.8OkFshCKEJVmdEt5HuxYgX/yTtr.e', '925556677', '1989-11-02', 'Sintra', '2025-04-18 22:10:00'),
(6, 'Sofia Martins', 'sofia.martins@outlook.pt', '$2b$10$.dHymKkqoahRSb6YmOiKJ.X2ffvOz572BJlL6ICc8PISMYTNvnuKG', '934442211', '2001-02-27', 'Cascais', '2025-05-07 13:30:00'),
(7, 'Tiago Rodrigues', 'tiago.rodrigues@gmail.com', '$2b$10$MxejrOeGA/t4/bzh9fMn5u/tWH0vJLj53B1r2qtOzYVg3.OvL5NlK', '913332244', '1983-07-19', 'Porto', '2025-05-20 19:45:00'),
(8, 'Ana Pereira', 'ana.pereira@sapo.pt', '$2b$10$W23ZsHAbjUTqpOVrqAKQYudazzIXXNFh65CoUN8JWAU5LAWy580gq', '968887766', '1990-12-05', 'Braga', '2025-06-02 11:00:00'),
(9, 'Miguel Costa', 'miguel.costa@gmail.com', '$2b$10$fGOuCNlRjOyPUzCkAcUfCeIALZXQeu5htP2J2RJ1zGcUQXdpb4Crm', '912223344', '1975-03-08', 'Setúbal', '2025-06-15 17:20:00'),
(10, 'Beatriz Gomes', 'beatriz.gomes@hotmail.com', '$2b$10$wOgCGkLfhgh2rj7LB7aH8O.0pOfbPLzSiZ60wROkbglRwd3TDcte2', '931119988', '1999-08-11', 'Palmela', '2025-07-03 20:55:00'),
(11, 'Rui Oliveira', 'rui.oliveira@gmail.com', '$2b$10$Ur7THtje9mCbR/opuN/8KecRU2iiAkXlpZE50.9rynlipv3HtCsr2', '926665544', '1968-10-25', 'Coimbra', '2025-07-21 08:40:00'),
(12, 'Carla Lopes', 'carla.lopes@sapo.pt', '$2b$10$oKxqt.tDW2LzAggncVX6Du7aCxyVhDpxx/L/.2Hnr1taaCWAtoeNy', NULL, '1987-05-16', 'Leiria', '2025-09-09 14:12:00'),
(13, 'Diogo Fernandes', 'diogo.fernandes@gmail.com', '$2b$10$f5M5sngSTsS7cdkoBPUD7O2vTz5c4gC5SC0hPyr50BcfXQCiTZxcO', '915557788', '2003-01-09', 'Lisboa', '2025-10-01 16:00:00'),
(14, 'Helena Ribeiro', 'helena.ribeiro@outlook.pt', '$2b$10$9XdTlFkqwQmnTvtwDfs.sea9YGZIP/C.izVkzd78M7TWGWzK7KCyW', '937778899', '1981-09-30', 'Évora', '2026-01-14 10:30:00'),
(15, 'Nuno Marques', 'nuno.marques@gmail.com', '$2b$10$Z8RVQx8x.xVaYoD/SoZQa..MngoHLmMQ49CKdr3GwSiLBY7hCnHUK', NULL, '1994-04-04', NULL, '2026-02-20 23:05:00'),
(16, 'Joana Pinto', 'joana.pinto@gmail.com', '$2b$10$kXPuHOZl4IZw3yRdafqKPurErKylM.gaMi/KYycj0NtX3xao/15PG', '918889900', '1997-12-21', 'Faro', '2026-04-11 12:45:00'),
(17, 'André Teixeira', 'andre.teixeira@hotmail.com', '$2b$10$OTCVk3CmIK6Um8p70wSAZ.EEo1xZxXDoDwOb4rWE4kF2odofi7RiK', NULL, NULL, NULL, '2026-09-28 19:10:00'),
(18, 'Catarina Moreira', 'catarina.moreira@sapo.pt', '$2b$10$BgQ7.0oWZU9J623ily4RIOmmUY6fZ1s74ehehv68mRmZq1KTW7wLm', NULL, NULL, NULL, '2026-10-30 09:20:00'),
(19, 'Bruno Lima', 'bruno.lima@gmail.com', '$2b$10$RIXH/ZUdLWcIfUIhfsBvzOg4mibf6EHTMJtSYC4KYH0WBr3USVfJq', NULL, NULL, NULL, '2026-11-04 20:10:00'),
(20, 'Afonso Raimundo', 'afonso.raimundo@example.com', '$2b$12$pggVej4WjMgffhrIZv8/4uV3qmMIJIXD14mgbVKpbhG6htY3fc32u', '987654321', NULL, NULL, '2026-11-08 21:13:19'),
(22, 'sdsadsaf', 'asdsdsaffd@asffsafd.com', '$2b$12$Mn2UrFexALLo8aqYm6fLZOVK2fA1IPlKwXHT9fy26ObFIAuigAmSm', NULL, NULL, NULL, '2026-11-08 21:14:15'),
(23, 'teste1', 'teste1@example.com', '$2b$12$xEJP8WA6.O37RD.bNbuL8up3G3KteRJ5Fl2ixy1pGxD2L8q7wq7g2', NULL, NULL, NULL, '2026-11-08 21:42:58'),
(24, 'a', 'a@a.com', '$2b$12$DtvsLV62UZDMIXSB10/A2uTTDy3mXpXhYDrpn0viS5lokwo4.Xjvy', NULL, NULL, NULL, '2026-11-20 17:38:25'),
(25, 'Antonio Silva', 'antoniosilva@example.com', '$2b$12$OCvZelZqCga2gWOwV9GCAuVZneJ/5rotSi3qq0JNc2G97Eko3F97m', NULL, NULL, NULL, '2026-12-01 21:02:34'),
(26, 'jacinto', 'jacinto@example.com', '$2b$12$aaDbhjke4pJQN3LVfXC13eGj1LYwkBEFCTvLLWZ1hVqUDXcZPahde', NULL, NULL, NULL, '2026-12-02 15:12:04'),
(27, 'Roberto Silva', 'robertosilva@gmail.com', '$2b$12$BpGBDxfUXk9ivKHUvJXCtOXk44JRUkGtWl2A9EmpxukvSfSRq.GlS', NULL, NULL, NULL, '2026-12-04 00:49:55'),
(28, 'Rodrigo', 'rodrigo@example.com', '$2b$12$Hz2QQg2xRSN0rW3BKqxLq.EplzCVWfdXUjBCb7GZ62DjhlXWjSdkW', NULL, NULL, NULL, '2026-12-04 15:23:35'),
(29, 'Constança Raimundo', 'constanca.s.raimundo@gmail.com', '$2b$12$qu.wYPQB2ThbVCi7DRPDzusff6B.mC7LFVz/WBpjhYr0OVWY8JKiy', NULL, NULL, NULL, '2026-12-08 18:20:00');

-- --------------------------------------------------------

--
-- Estrutura da tabela `veiculo`
--

CREATE TABLE `veiculo` (
  `vei_id` int NOT NULL,
  `vei_uti_id` int NOT NULL,
  `vei_tipo` varchar(10) NOT NULL DEFAULT 'Carro',
  `vei_marca` varchar(30) NOT NULL,
  `vei_modelo` varchar(40) NOT NULL,
  `vei_matricula` varchar(10) NOT NULL,
  `vei_ano` int DEFAULT NULL,
  `vei_cor` varchar(20) DEFAULT NULL,
  `vei_tve_id` int DEFAULT NULL,
  `vei_lugares` int DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Extraindo dados da tabela `veiculo`
--

INSERT INTO `veiculo` (`vei_id`, `vei_uti_id`, `vei_tipo`, `vei_marca`, `vei_modelo`, `vei_matricula`, `vei_ano`, `vei_cor`, `vei_tve_id`, `vei_lugares`) VALUES
(1, 1, 'Carro', 'BMW', 'Série 3 Touring', '45-RT-12', 2016, 'Cinzento', 1, 5),
(2, 1, 'Mota', 'Honda', 'Africa Twin', 'AH-21-PL', 2021, 'Vermelho', 2, 2),
(3, 2, 'Carro', 'Mazda', 'MX-5', 'AB-34-CD', 2020, 'Vermelho', 1, 2),
(4, 3, 'Carro', 'Porsche', '911 Carrera', '12-34-LX', 1999, 'Prata', 1, 4),
(5, 3, 'Carro', 'Volkswagen', 'Golf GTI', 'BF-67-TR', 2022, 'Branco', 1, 5),
(6, 4, 'Mota', 'Yamaha', 'MT-07', 'BG-12-MO', 2023, 'Azul', 2, 2),
(7, 5, 'Mota', 'BMW', 'R 1250 GS', '88-ZX-41', 2019, 'Branco', 2, 2),
(8, 5, 'Carro', 'Toyota', 'GR86', 'BL-90-PS', 2023, 'Preto', 1, 4),
(9, 6, 'Carro', 'Mini', 'Cooper S', 'AT-55-SM', 2021, 'Verde', 1, 4),
(10, 7, 'Mota', 'Ducati', 'Monster', 'BH-03-TR', 2023, 'Vermelho', 2, 2),
(11, 7, 'Carro', 'Volkswagen', 'Carocha 1300', 'LO-45-12', 1972, 'Azul', 1, 4),
(12, 8, 'Carro', 'Peugeot', '208 GTi', '76-UV-33', 2018, 'Amarelo', 1, 5),
(13, 9, 'Mota', 'Harley-Davidson', 'Sportster 883', '23-PO-98', 2010, 'Preto', 2, 2),
(14, 9, 'Carro', 'Mercedes-Benz', 'SL 500', '91-56-HN', 1996, 'Preto', 1, 2),
(15, 10, 'Mota', 'Honda', 'CB500F', 'BC-77-BG', 2022, 'Preto', 2, 2),
(16, 11, 'Carro', 'Alfa Romeo', 'Giulia Super', 'MN-12-34', 1974, 'Vermelho', 1, 5),
(17, 11, 'Carro', 'Volvo', 'XC60', 'AZ-88-RO', 2021, 'Cinzento', 1, 5),
(18, 12, 'Mota', 'Vespa', 'GTS 300', 'BD-45-CL', 2022, NULL, 3, 2),
(19, 14, 'Carro', 'Fiat', '500', 'BN-10-HR', 2024, 'Branco', 1, 4),
(20, 15, 'Mota', 'KTM', '390 Duke', 'BP-66-NM', NULL, 'Laranja', 2, 2),
(21, 16, 'Carro', 'Renault', 'Clio RS', '54-QZ-21', 2014, 'Azul', 1, 5),
(22, 16, 'Mota', 'Kawasaki', 'Z650', 'BQ-23-JP', 2025, 'Verde', 2, 2),
(23, 17, 'Mota', 'Honda', 'CBR125R', 'BV-08-AT', 2026, 'Branco', 2, 2),
(24, 13, 'Carro', 'Seat', 'Ibiza FR', '18-XS-77', 2016, 'Branco', 1, 5),
(25, 20, 'Carro', 'teste', 'teste', '11AQA1', NULL, NULL, 1, NULL),
(26, 20, 'Carro', 'aaaaa', 'aaaaaa', '12E124', NULL, NULL, 1, NULL),
(27, 20, 'Carro', 'aaaa', 'bbbb', '111AAA111', NULL, NULL, 1, NULL),
(28, 20, 'Carro', 'teste', 'teste', '11AA11', NULL, NULL, 1, NULL),
(29, 20, 'Carro', 'mini', 'cooper', 'AAAAAA', NULL, NULL, 1, NULL),
(30, 20, 'Carro', 'Aaaaaa', 'Chuvinha', 'QWEDDXX', NULL, NULL, 1, NULL),
(31, 20, 'Mota', 'Ahahah', 'Heieidbs', 'AAA111AA', NULL, NULL, 2, NULL),
(32, 20, 'Carro', 'BMW', 'Serie1', 'AA01AA', NULL, NULL, 1, NULL),
(33, 25, 'Carro', 'bmw', 'm3', 'AS35OL', NULL, NULL, 1, NULL),
(34, 26, 'Mota', 'Ducati', 'multistrada', 'BB22CC', NULL, NULL, 2, NULL),
(35, 27, 'Mota', 'Yamaha', 'Mt-07', 'AA45CC', NULL, NULL, 2, NULL),
(36, 28, 'Carro', 'BMW', 'M3', 'AA44CC', NULL, NULL, 1, NULL),
(37, 8, 'Todo-o-ter', 'Land Rover', 'Defender 110', '62-HB-90', 2012, 'Verde', 4, 5),
(39, 20, 'Mota', 'Honda', 'PCX 125', 'SC-00-01', NULL, NULL, 2, 2),
(40, 29, 'Mota', 'Porsche', '911 Carrera', 'AA30BG', NULL, NULL, 5, 5);

--
-- Índices para tabelas despejadas
--

--
-- Índices para tabela `edicao`
--
ALTER TABLE `edicao`
  ADD PRIMARY KEY (`edi_id`),
  ADD UNIQUE KEY `edi_convite_hash` (`edi_convite_hash`),
  ADD KEY `edi_pas_id` (`edi_pas_id`);

--
-- Índices para tabela `funcao`
--
ALTER TABLE `funcao`
  ADD PRIMARY KEY (`fun_id`),
  ADD UNIQUE KEY `fun_nome` (`fun_nome`);

--
-- Índices para tabela `inscricao`
--
ALTER TABLE `inscricao`
  ADD PRIMARY KEY (`ins_id`),
  ADD UNIQUE KEY `uq_inscricao_utilizador_passeio` (`ins_uti_id`,`ins_pas_id`),
  ADD KEY `fk_inscricao_passeio` (`ins_pas_id`),
  ADD KEY `fk_inscricao_veiculo` (`ins_vei_id`);

--
-- Índices para tabela `participacao`
--
ALTER TABLE `participacao`
  ADD PRIMARY KEY (`par_id`),
  ADD UNIQUE KEY `par_edi_id` (`par_edi_id`,`par_uti_id`),
  ADD KEY `par_uti_id` (`par_uti_id`),
  ADD KEY `par_tpa_id` (`par_tpa_id`),
  ADD KEY `par_vei_id` (`par_vei_id`);

--
-- Índices para tabela `passeio`
--
ALTER TABLE `passeio`
  ADD PRIMARY KEY (`pas_id`),
  ADD UNIQUE KEY `uq_passeio_convite_hash` (`pas_convite_hash`),
  ADD KEY `fk_passeio_utilizador` (`pas_uti_id`);

--
-- Índices para tabela `passeio_ponto_interesse`
--
ALTER TABLE `passeio_ponto_interesse`
  ADD PRIMARY KEY (`ppi_id`),
  ADD UNIQUE KEY `ppi_pas_id` (`ppi_pas_id`,`ppi_pin_id`),
  ADD UNIQUE KEY `ppi_pas_id_2` (`ppi_pas_id`,`ppi_ordem`),
  ADD KEY `ppi_pin_id` (`ppi_pin_id`);

--
-- Índices para tabela `ponto_interesse`
--
ALTER TABLE `ponto_interesse`
  ADD PRIMARY KEY (`pin_id`);

--
-- Índices para tabela `recuperacao_password`
--
ALTER TABLE `recuperacao_password`
  ADD PRIMARY KEY (`rec_id`),
  ADD UNIQUE KEY `uq_recuperacao_token` (`rec_token_hash`),
  ADD KEY `ix_recuperacao_utilizador_criacao` (`rec_uti_id`,`rec_data_criacao`);

--
-- Índices para tabela `staff`
--
ALTER TABLE `staff`
  ADD PRIMARY KEY (`sta_id`),
  ADD UNIQUE KEY `sta_uti_id` (`sta_uti_id`);

--
-- Índices para tabela `staff_edicao`
--
ALTER TABLE `staff_edicao`
  ADD PRIMARY KEY (`sed_id`),
  ADD UNIQUE KEY `sed_edi_id` (`sed_edi_id`,`sed_sta_id`,`sed_fun_id`),
  ADD KEY `sed_sta_id` (`sed_sta_id`),
  ADD KEY `sed_fun_id` (`sed_fun_id`);

--
-- Índices para tabela `tipo_participacao`
--
ALTER TABLE `tipo_participacao`
  ADD PRIMARY KEY (`tpa_id`),
  ADD UNIQUE KEY `tpa_nome` (`tpa_nome`);

--
-- Índices para tabela `tipo_veiculo`
--
ALTER TABLE `tipo_veiculo`
  ADD PRIMARY KEY (`tve_id`),
  ADD UNIQUE KEY `tve_nome` (`tve_nome`);

--
-- Índices para tabela `utilizador`
--
ALTER TABLE `utilizador`
  ADD PRIMARY KEY (`uti_id`),
  ADD UNIQUE KEY `uq_utilizador_email` (`uti_email`);

--
-- Índices para tabela `veiculo`
--
ALTER TABLE `veiculo`
  ADD PRIMARY KEY (`vei_id`),
  ADD UNIQUE KEY `uq_veiculo_matricula` (`vei_matricula`),
  ADD KEY `fk_veiculo_utilizador` (`vei_uti_id`),
  ADD KEY `fk_veiculo_tipo_veiculo` (`vei_tve_id`);

--
-- AUTO_INCREMENT de tabelas despejadas
--

--
-- AUTO_INCREMENT de tabela `edicao`
--
ALTER TABLE `edicao`
  MODIFY `edi_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=63;

--
-- AUTO_INCREMENT de tabela `funcao`
--
ALTER TABLE `funcao`
  MODIFY `fun_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT de tabela `inscricao`
--
ALTER TABLE `inscricao`
  MODIFY `ins_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=145;

--
-- AUTO_INCREMENT de tabela `participacao`
--
ALTER TABLE `participacao`
  MODIFY `par_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=193;

--
-- AUTO_INCREMENT de tabela `passeio`
--
ALTER TABLE `passeio`
  MODIFY `pas_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=57;

--
-- AUTO_INCREMENT de tabela `passeio_ponto_interesse`
--
ALTER TABLE `passeio_ponto_interesse`
  MODIFY `ppi_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=42;

--
-- AUTO_INCREMENT de tabela `ponto_interesse`
--
ALTER TABLE `ponto_interesse`
  MODIFY `pin_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=39;

--
-- AUTO_INCREMENT de tabela `recuperacao_password`
--
ALTER TABLE `recuperacao_password`
  MODIFY `rec_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT de tabela `staff`
--
ALTER TABLE `staff`
  MODIFY `sta_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT de tabela `staff_edicao`
--
ALTER TABLE `staff_edicao`
  MODIFY `sed_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=51;

--
-- AUTO_INCREMENT de tabela `tipo_participacao`
--
ALTER TABLE `tipo_participacao`
  MODIFY `tpa_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT de tabela `tipo_veiculo`
--
ALTER TABLE `tipo_veiculo`
  MODIFY `tve_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT de tabela `utilizador`
--
ALTER TABLE `utilizador`
  MODIFY `uti_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=30;

--
-- AUTO_INCREMENT de tabela `veiculo`
--
ALTER TABLE `veiculo`
  MODIFY `vei_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=41;

--
-- Restrições para despejos de tabelas
--

--
-- Limitadores para a tabela `edicao`
--
ALTER TABLE `edicao`
  ADD CONSTRAINT `edicao_ibfk_1` FOREIGN KEY (`edi_pas_id`) REFERENCES `passeio` (`pas_id`);

--
-- Limitadores para a tabela `inscricao`
--
ALTER TABLE `inscricao`
  ADD CONSTRAINT `fk_inscricao_passeio` FOREIGN KEY (`ins_pas_id`) REFERENCES `passeio` (`pas_id`),
  ADD CONSTRAINT `fk_inscricao_utilizador` FOREIGN KEY (`ins_uti_id`) REFERENCES `utilizador` (`uti_id`),
  ADD CONSTRAINT `fk_inscricao_veiculo` FOREIGN KEY (`ins_vei_id`) REFERENCES `veiculo` (`vei_id`) ON DELETE SET NULL;

--
-- Limitadores para a tabela `participacao`
--
ALTER TABLE `participacao`
  ADD CONSTRAINT `participacao_ibfk_1` FOREIGN KEY (`par_edi_id`) REFERENCES `edicao` (`edi_id`),
  ADD CONSTRAINT `participacao_ibfk_2` FOREIGN KEY (`par_uti_id`) REFERENCES `utilizador` (`uti_id`),
  ADD CONSTRAINT `participacao_ibfk_3` FOREIGN KEY (`par_tpa_id`) REFERENCES `tipo_participacao` (`tpa_id`),
  ADD CONSTRAINT `participacao_ibfk_4` FOREIGN KEY (`par_vei_id`) REFERENCES `veiculo` (`vei_id`) ON DELETE SET NULL;

--
-- Limitadores para a tabela `passeio`
--
ALTER TABLE `passeio`
  ADD CONSTRAINT `fk_passeio_utilizador` FOREIGN KEY (`pas_uti_id`) REFERENCES `utilizador` (`uti_id`);

--
-- Limitadores para a tabela `passeio_ponto_interesse`
--
ALTER TABLE `passeio_ponto_interesse`
  ADD CONSTRAINT `passeio_ponto_interesse_ibfk_1` FOREIGN KEY (`ppi_pas_id`) REFERENCES `passeio` (`pas_id`),
  ADD CONSTRAINT `passeio_ponto_interesse_ibfk_2` FOREIGN KEY (`ppi_pin_id`) REFERENCES `ponto_interesse` (`pin_id`);

--
-- Limitadores para a tabela `recuperacao_password`
--
ALTER TABLE `recuperacao_password`
  ADD CONSTRAINT `fk_recuperacao_utilizador` FOREIGN KEY (`rec_uti_id`) REFERENCES `utilizador` (`uti_id`) ON DELETE CASCADE;

--
-- Limitadores para a tabela `staff`
--
ALTER TABLE `staff`
  ADD CONSTRAINT `staff_ibfk_1` FOREIGN KEY (`sta_uti_id`) REFERENCES `utilizador` (`uti_id`);

--
-- Limitadores para a tabela `staff_edicao`
--
ALTER TABLE `staff_edicao`
  ADD CONSTRAINT `staff_edicao_ibfk_1` FOREIGN KEY (`sed_edi_id`) REFERENCES `edicao` (`edi_id`),
  ADD CONSTRAINT `staff_edicao_ibfk_2` FOREIGN KEY (`sed_sta_id`) REFERENCES `staff` (`sta_id`),
  ADD CONSTRAINT `staff_edicao_ibfk_3` FOREIGN KEY (`sed_fun_id`) REFERENCES `funcao` (`fun_id`);

--
-- Limitadores para a tabela `veiculo`
--
ALTER TABLE `veiculo`
  ADD CONSTRAINT `fk_veiculo_tipo_veiculo` FOREIGN KEY (`vei_tve_id`) REFERENCES `tipo_veiculo` (`tve_id`),
  ADD CONSTRAINT `fk_veiculo_utilizador` FOREIGN KEY (`vei_uti_id`) REFERENCES `utilizador` (`uti_id`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
