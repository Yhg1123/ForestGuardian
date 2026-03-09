/**
 * 本机 MySQL 后端 API 地址配置
 * - 为空字符串：使用分布式 KV 同步（默认）
 * - 设置为本机地址：手机/TV 两端从同一 MySQL 后端拉取/提交数据，实现两端一致
 *
 * 使用方式：
 * 1. 在电脑上启动 server：cd server && npm i && 复制 .env.example 为 .env 填 MySQL 密码，npm start
 * 2. 将下方 BASE_URL 改为你电脑的地址（模拟器用 10.0.2.2:3000 或本机局域网 IP，真机用电脑局域网 IP）
 * 3. 重新编译运行 App，即可从 MySQL 同步
 */
export interface ApiConfigType {
  BASE_URL: string;
}

const apiConfigImpl: ApiConfigType = {
  /** 后端 API 根地址。模拟器访问本机：http://10.0.2.2:3000；若连不上可试 http://127.0.0.1:3000 或电脑局域网 IP（如 http://192.168.1.100:3000）*/
  BASE_URL: 'http://10.0.2.2:3000'
};

export const ApiConfig: ApiConfigType = apiConfigImpl;

export function getApiBaseUrl(): string {
  return ApiConfig.BASE_URL;
}

export function useRemoteApi(): boolean {
  const url = getApiBaseUrl();
  return typeof url === 'string' && url.length > 0;
}
